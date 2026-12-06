{
  pkgs,
  pi,
  llama,
}:
let
  scripts = ./scripts;
  mkApp =
    name: runtimeInputs: parts:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = pkgs.lib.concatStringsSep "\n" ([ (builtins.readFile (scripts + /common.sh)) ] ++ parts);
    };
  http = builtins.readFile (scripts + /http.sh);
  piClient = builtins.readFile (scripts + /pi.sh);
  cache = builtins.readFile (scripts + /cache.sh);
  server = builtins.readFile (scripts + /server.sh);
  withServer =
    name: inputs: parts:
    mkApp name
      (
        [
          pkgs.coreutils
          pkgs.curl
          pkgs.flock
          llama
        ]
        ++ inputs
      )
      (
        [
          cache
          http
          server
        ]
        ++ parts
      );
in
{
  launcher =
    withServer "local-ai"
      [ pkgs.jq pi ]
      [
        piClient
        (builtins.readFile (scripts + /launch.sh))
      ];
  serve = withServer "pinix-serve" [ ] [ (builtins.readFile (scripts + /serve.sh)) ];
  connect =
    mkApp "pinix-connect"
      [ pkgs.coreutils pkgs.curl pkgs.jq pi ]
      [
        http
        piClient
        (builtins.readFile (scripts + /connect.sh))
      ];
  bench =
    withServer "local-ai-bench"
      [ pkgs.python3 ]
      [
        "bench_script=${./bench.py}"
        (builtins.readFile (scripts + /bench.sh))
      ];
  models =
    mkApp "local-ai-models"
      [ pkgs.coreutils ]
      [
        cache
        (builtins.readFile (scripts + /models.sh))
      ];
  prune =
    mkApp "local-ai-prune"
      [ pkgs.coreutils pkgs.flock ]
      [
        cache
        (builtins.readFile (scripts + /prune.sh))
      ];
}
