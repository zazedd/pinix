# pinix

Opinionated Pi launcher for local and remote llama.cpp models.

```sh
nix run github:zazedd/pinix#                            # Run Pi with Inkling 2 Mini and codemode.
nix run github:zazedd/pinix# -- --model owner/repo      # Run a GGUF model.
nix run github:zazedd/pinix#models                      # List cached models, sizes, and last use.
nix run github:zazedd/pinix#bench -- --model owner/repo # Measure first-token latency and generation speed.
nix run github:zazedd/pinix#prune -- 30                 # Remove models unused for 30 days.

## run model and pi separately
# server running inference
nix run github:zazedd/pinix#serve -- --model owner/repo --port <port>

# client
ssh -N -L 127.0.0.1:<port>:127.0.0.1:<port> user@gpu-host
nix run github:zazedd/pinix#connect -- --url http://127.0.0.1:<port>
```

The Inkling preset reserves room for answers and compaction summaries by limiting
reasoning to 1,536 tokens. Set `LLAMA_ARG_THINK_BUDGET` to override that limit.
