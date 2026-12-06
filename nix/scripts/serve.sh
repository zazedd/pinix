usage='Usage: pinix-serve [--model owner/repo[:quant]] [--port PORT]'
if [[ "${1:-}" == --help || "${1:-}" == -h ]]; then
  printf '%s\n' "$usage"
  exit 0
fi

parse_args "$@"
(( ${#args[@]} == 0 )) || die "$usage"
start_server
printf 'Serving %s at %s (Ctrl-C to stop).\n' "$model" "$endpoint" >&2
if wait "$server_pid"; then
  :
else
  status=$?
  tail -n 60 "$log" >&2
  exit "$status"
fi
