parse_args() {
  model=thinkingmachines/Inkling-2-Mini
  port="$default_port"
  args=()
  while (( $# )); do
    case "$1" in
      --model)
        (( $# >= 2 )) || die 'Missing --model value.'
        model="$2"
        shift 2
        ;;
      --model=*)
        model="${1#*=}"
        shift
        ;;
      --port)
        (( $# >= 2 )) || die 'Missing --port value.'
        port="$2"
        shift 2
        ;;
      --port=*)
        port="${1#*=}"
        shift
        ;;
      --)
        args+=("$@")
        break
        ;;
      *)
        args+=("$1")
        shift
        ;;
    esac
  done

  local part='[A-Za-z0-9_][A-Za-z0-9_.-]*'
  [[ "$model" =~ ^$part/$part(:$part)?$ ]] || die 'Use --model owner/repo[:quant].'
  id="${model#*/}"
  id="${id%%:*}"
  if ! [[ "$port" =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then
    die 'Use --port 1–65535.'
  fi
  endpoint="http://127.0.0.1:$port"
}

configure_model() {
  repo="$model"
  source_args=()
  if [[ "${model,,}" == thinkingmachines/inkling-2-mini ]]; then
    repo=bartowski/thinkingmachines_Inkling-2-Mini-GGUF:IQ4_XS
    source_args+=(--no-mmproj)
    export LLAMA_ARG_THINK_BUDGET="${LLAMA_ARG_THINK_BUDGET:-1536}"
    if [[ "$OSTYPE" == darwin* ]]; then
      export LLAMA_ARG_UBATCH="${LLAMA_ARG_UBATCH:-256}"
    fi
  fi
  source_args+=(-hf "$repo")
}

stop_server() {
  kill "$server_pid" 2>/dev/null || true
  wait "$server_pid" 2>/dev/null || true
  rm -f "$log"
  touch "$marker"
}

wait_for_server() {
  local deadline=$((SECONDS + 300))
  until server_get health >/dev/null; do
    if ! kill -0 "$server_pid" 2>/dev/null || (( SECONDS >= deadline )); then
      tail -n 60 "$log" >&2
      exit 1
    fi
    sleep 0.5
  done
}

start_server() {
  local ctx_size="${PINIX_CONTEXT_SIZE:-32768}"
  [[ "$ctx_size" =~ ^[1-9][0-9]*$ ]] || die 'PINIX_CONTEXT_SIZE must be a positive integer.'
  if (true >"/dev/tcp/127.0.0.1/$port") 2>/dev/null; then
    die "Port $port is already in use."
  fi

  lock_cache
  configure_model
  export HF_HUB_CACHE="$cache/$repo/hub"
  mkdir -p "$HF_HUB_CACHE"
  marker="$cache/$repo/last-used"
  touch "$marker"
  llama download "${source_args[@]}" >&2

  log=$(mktemp)
  printf 'Loading %s…\n' "$model" >&2
  llama-server --offline "${source_args[@]}" --alias "$id" \
    --host 127.0.0.1 --port "$port" --ctx-size "$ctx_size" --parallel 1 >"$log" 2>&1 &
  server_pid=$!
  trap stop_server EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  wait_for_server
}
