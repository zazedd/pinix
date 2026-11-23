cache="${XDG_CACHE_HOME:-$HOME/.cache}/local-ai/models"

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

lock_cache() {
  mkdir -p "$cache"
  exec 9>"$cache/.lock"
  flock -n 9 || die 'Close the other local-ai process first.'
}

each_model() {
  local marker dir used
  for marker in "$cache"/*/*/last-used; do
    dir="${marker%/*}"
    [[ -f "$marker" && ! -L "$dir" && ! -L "${dir%/*}" ]] || continue
    used=$(stat -c %Y -- "$marker" 2>/dev/null) || continue
    "$1" "$dir" "$used"
  done
}
