{ pkgs }:
let
  inherit (pkgs) lib stdenv;
  linux = stdenv.hostPlatform.isLinux;
  release = "b12600";
  asset =
    {
      aarch64-darwin = {
        platform = "macos-arm64";
        hash = "sha256-nO1vjLzpFZaKhl3tdxjCxNFKaYdr+av1RFM67Jt26XU=";
      };
      aarch64-linux = {
        platform = "ubuntu-arm64";
        hash = "sha256-XpSIizylPyA7uJQHbwGbqtYND2Qmwg+hPm49W312nr4=";
      };
      x86_64-linux = {
        platform = "ubuntu-x64";
        hash = "sha256-2lJMcfndCZE98pJku3IpuZot6C2KJuaQLmkh1BNWDW0=";
      };
    }
    .${stdenv.hostPlatform.system};
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "llama-cpp-bin";
  version = release;

  src = pkgs.fetchurl {
    url = "https://github.com/ggml-org/llama.cpp/releases/download/${release}/llama-${release}-bin-${asset.platform}.tar.gz";
    inherit (asset) hash;
  };

  nativeBuildInputs = lib.optionals linux [ pkgs.autoPatchelfHook ];
  buildInputs = lib.optionals linux [
    stdenv.cc.cc.lib
    pkgs.openssl
  ];

  dontBuild = true;
  dontFixup = !linux; # keep the signed macOS binaries and dylibs intact.

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin"
    cp -R . "$out/bin/"
    runHook postInstall
  '';

  preFixup = lib.optionalString linux ''
    addAutoPatchelfSearchPath "$out/bin"
  '';
}
