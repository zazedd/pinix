show_model() {
  local size date
  size=$(du -sh -- "$1" 2>/dev/null) || return 0
  date=$(date -u -d "@$2" '+%Y-%m-%d %H:%M UTC')
  printf '%s\t%s\t%s\n' "${size%%$'\t'*}" "$date" "${1#"$cache/"}"
}

printf 'SIZE\tLAST USED\t\tMODEL\n'
each_model show_model
