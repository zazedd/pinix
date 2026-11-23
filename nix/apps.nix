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
      text = pkgs.lib.concatStringsSep "\n" parts;
    };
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
          server
        ]
        ++ parts
      );
in
{
  launcher = withServer "local-ai" [ pkgs.jq pi ] [ (builtins.readFile (scripts + /launch.sh)) ];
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
