# pinix

Opinionated pi harness for local models

```sh
nix run github:zazedd/pinix#                            # Run Pi with Inkling 2 Mini and codemode.
nix run github:zazedd/pinix# -- --model owner/repo      # Run a GGUF model.
nix run github:zazedd/pinix#models                      # List cached models, sizes, and last use.
nix run github:zazedd/pinix#bench -- --model owner/repo # Measure first-token latency and generation speed.
nix run github:zazedd/pinix#prune -- 30                 # Remove models unused for 30 days.
```

The Inkling preset reserves room for answers and compaction summaries by limiting
reasoning to 1,536 tokens. Set `LLAMA_ARG_THINK_BUDGET` to override that limit.
