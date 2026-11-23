parse_args "$@"
start_server

printf 'Model: %s\n' "$model"
python3 "$bench_script" "$endpoint/v1/chat/completions" "$id" "${args[@]}" 9>&-
