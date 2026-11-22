# pinix

```sh
nix run .#                             # Run Pi with Inkling 2 Mini.
nix run .# -- --model owner/repo       # Run a GGUF model.
nix run .#models                       # List cached models, sizes, and last use.
nix run .#bench -- --model owner/repo  # Measure first-token latency and generation speed.
nix run .#prune -- 30                  # Remove models unused for 30 days.
```
