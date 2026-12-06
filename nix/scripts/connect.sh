endpoint="http://127.0.0.1:$default_port"
args=()
while (( $# )); do
  case "$1" in
    --url)
      (( $# >= 2 )) || die 'Missing --url value.'
      endpoint="$2"
      shift 2
      ;;
    --url=*)
      endpoint="${1#*=}"
      shift
      ;;
    --help|-h)
      printf '%s\n' 'Usage: pinix-connect [--url http://HOST:PORT] [-- PI_ARGS...]'
      exit 0
      ;;
    --)
      shift
      args+=("$@")
      break
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done

endpoint="${endpoint%/}"
url_pattern='^https?://[^/[:space:]@?#]+(/[^[:space:]@?#]*)?$'
[[ "$endpoint" =~ $url_pattern && "$endpoint" != */v1 ]] ||
  die 'Use --url with the llama-server base URL (http(s)://HOST[:PORT], without /v1).'

if ! id=$(server_get v1/models | jq -er '
  .data | select(length == 1) | .[0].id | select(type == "string" and length > 0)
'); then
  die "Could not discover a single model at $endpoint/v1/models. Is llama-server ready?"
fi
model="$id"

# Separate Pi state per endpoint so a connection cannot overwrite another
# server's model configuration or the default launcher's configuration.
key=$(printf '%s' "$endpoint" | sha256sum)
run_pi "connections/${key%% *}/pi"
