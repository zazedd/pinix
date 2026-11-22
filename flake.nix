{
  description = "Pi with local Hugging Face GGUF models";

  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    flake-utils.inputs.systems.follows = "llm-agents/systems";
    llm-agents.url = "github:numtide/llm-agents.nix";
    nixpkgs.follows = "llm-agents/nixpkgs";
  };

  outputs =
    {
      flake-utils,
      llm-agents,
      nixpkgs,
      ...
    }:
    flake-utils.lib.eachSystem [ "aarch64-darwin" "aarch64-linux" "x86_64-linux" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        pi = llm-agents.packages.${system}.pi;
        llama = import ./nix/llama.nix { inherit pkgs; };
        inherit (import ./nix/apps.nix { inherit pkgs pi llama; })
          launcher
          prune
          models
          bench
          ;
        app =
          drv: description: flake-utils.lib.mkApp { inherit drv; } // { meta = { inherit description; }; };
      in
      {
        formatter = pkgs.nixfmt-tree;
        packages = {
          default = launcher;
          pinix = launcher;
          inherit
            llama
            pi
            prune
            models
            bench
            ;
        };
        apps = {
          default = app launcher "Run pi with a local model";
          prune = app prune "Remove unused models";
          models = app models "List cached models";
          bench = app bench "Measure local inference speed";
        };
      }
    );
}
