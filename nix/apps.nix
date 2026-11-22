{
  pkgs,
  pi,
  llama,
}:
let
  port = "19931";
  endpoint = "http://127.0.0.1:${port}";
  cacheRoot = ''
    cache="''${XDG_CACHE_HOME:-$HOME/.cache}/local-ai/models"
  '';
  eachModel = ''
    each_model() {
      local marker dir used
      for marker in "$cache"/*/*/last-used; do
        dir="''${marker%/*}"
        [[ -f "$marker" && ! -L "$dir" && ! -L "''${dir%/*}" ]] || continue
        used=$(stat -c %Y -- "$marker" 2>/dev/null) || continue
        "$1" "$dir" "$used"
      done
    }
  '';
  lockCache = ''
    die() { echo "$*" >&2; exit 1; }
    ${cacheRoot}
    mkdir -p "$cache"
    exec 9>"$cache/.lock"
    flock -n 9 || die 'Close the other local-ai process first.'
  '';
  withServer =
    {
      name,
      inputs,
      run,
    }:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        pkgs.coreutils
        pkgs.curl
        pkgs.flock
        llama
      ]
      ++ inputs;
      text = ''
        ${lockCache}
        model=thinkingmachines/Inkling-2-Mini
        args=()
        while (( $# )); do
          case "$1" in
            --model)
              (( $# >= 2 )) || die 'Missing --model value.'
              model="$2"
              shift 2
              ;;
            --model=*) model="''${1#*=}"; shift ;;
            --) args+=("$@"); break ;;
            *) args+=("$1"); shift ;;
          esac
        done
        part='[A-Za-z0-9_][A-Za-z0-9_.-]*'
        [[ "$model" =~ ^$part/$part(:$part)?$ ]] || die 'Use --model owner/repo[:quant].'

        repo="$model"
        extra=()
        if [[ "''${model,,}" == thinkingmachines/inkling-2-mini ]]; then
          repo=bartowski/thinkingmachines_Inkling-2-Mini-GGUF:IQ4_XS
          extra=(--no-mmproj)
        fi
        source_args=(-hf "$repo" "''${extra[@]}")
        id="''${model#*/}"
        id="''${id%%:*}"

        if (true > /dev/tcp/127.0.0.1/${port}) 2>/dev/null; then
          die 'Port ${port} is already in use.'
        fi

        export HF_HUB_CACHE="$cache/$repo/hub"
        mkdir -p "$HF_HUB_CACHE"
        marker="$cache/$repo/last-used"
        touch "$marker"
        llama download "''${source_args[@]}"

        log=$(mktemp)
        echo "Loading $model…" >&2
        llama-server --offline "''${source_args[@]}" --alias "$id" \
          --host 127.0.0.1 --port ${port} --ctx-size 8192 --parallel 1 >"$log" 2>&1 &
        server_pid=$!
        cleanup() {
          kill "$server_pid" 2>/dev/null || true
          wait "$server_pid" 2>/dev/null || true
          rm -f "$log"
          touch "$marker"
        }
        trap cleanup EXIT
        trap 'exit 130' INT
        trap 'exit 143' TERM

        server_get() { curl --noproxy '*' --fail --silent --max-time 2 "${endpoint}/$1"; }
        deadline=$((SECONDS + 300))
        until server_get health >/dev/null; do
          if ! kill -0 "$server_pid" 2>/dev/null || (( SECONDS >= deadline )); then
            tail -n 60 "$log" >&2
            exit 1
          fi
          sleep 0.5
        done

        ${run}
      '';
    };
in
{
  launcher = withServer {
    name = "local-ai";
    inputs = [
      pkgs.jq
      pi
    ];
    run = ''
      export PI_CODING_AGENT_DIR="''${XDG_DATA_HOME:-$HOME/.local/share}/local-ai/pi"
      mkdir -p "$PI_CODING_AGENT_DIR"
      rm -f "$PI_CODING_AGENT_DIR/models.json"
      server_get props | jq --arg id "$id" --arg name "$model" --arg baseUrl '${endpoint}/v1' '
        .default_generation_settings.n_ctx as $ctx |
        {providers: {local: {
          $baseUrl, api: "openai-completions", apiKey: "local",
          models: [{
            $id, $name, contextWindow: $ctx,
            maxTokens: ([2048, ($ctx / 4 | floor)] | min),
            input: (if .modalities.vision then ["text", "image"] else ["text"] end)
          }]
        }}}
      ' > "$PI_CODING_AGENT_DIR/models.json"

      pi --model "local/$id" "''${args[@]}" 9>&-
    '';
  };

  bench = withServer {
    name = "local-ai-bench";
    inputs = [ pkgs.python3 ];
    run = ''
      echo "Model: $model"
      python3 ${./bench.py} '${endpoint}/v1/chat/completions' "$id" "''${args[@]}" 9>&-
    '';
  };

  models = pkgs.writeShellApplication {
    name = "local-ai-models";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      ${cacheRoot}
      ${eachModel}
      show_model() {
        local size date
        size=$(du -sh -- "$1" 2>/dev/null) || return 0
        date=$(date -u -d "@$2" '+%Y-%m-%d %H:%M UTC')
        printf '%s\t%s\t%s\n' "''${size%%$'\t'*}" "$date" "''${1#"$cache/"}"
      }
      printf 'SIZE\tLAST USED\t\tMODEL\n'
      each_model show_model
    '';
  };

  prune = pkgs.writeShellApplication {
    name = "local-ai-prune";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.flock
    ];
    text = ''
      ${lockCache}
      ${eachModel}
      days="''${1:-30}"
      (( $# <= 1 )) && [[ "$days" =~ ^[1-9][0-9]{0,4}$ ]] || die 'Usage: nix run .#prune -- [days]'
      cutoff=$(( $(date +%s) - days * 86400 ))
      remove_old_model() {
        (( $2 <= cutoff )) || return 0
        rm -rf -- "$1"
        printf 'Removed %s\n' "''${1#"$cache/"}"
      }
      each_model remove_old_model
    '';
  };
}
