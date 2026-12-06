default_port=19931

server_get() {
  curl --globoff --noproxy '*' --fail --silent --max-time 2 -- "$endpoint/$1"
}
