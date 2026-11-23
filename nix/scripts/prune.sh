remove_old_model() {
  (( $2 <= cutoff )) || return 0
  rm -rf -- "$1"
  printf 'Removed %s\n' "${1#"$cache/"}"
}

days="${1:-30}"
(( $# <= 1 )) && [[ "$days" =~ ^[1-9][0-9]{0,4}$ ]] || die 'Usage: nix run .#prune -- [days]'
lock_cache
cutoff=$(( $(date +%s) - days * 86400 ))
each_model remove_old_model
