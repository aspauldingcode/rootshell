# Nix module for building Rust WASM packages
# Can be imported and used in other flakes

{ pkgs, lib, rust-overlay }:

let
  # Create a Rust toolchain with WASM support
  mkWasmRustToolchain = { targets ? [ "wasm32-wasip1" ] }:
    pkgs.rust-bin.stable.latest.default.override {
      inherit targets;
    };

  # Build a Rust WASM package
  mkWasmRustPackage = {
    pname,
    version ? "0.1.0",
    src,
    cargoToml ? "${src}/Cargo.toml",
    additionalTargets ? [],
    buildPhase ? null,
    installPhase ? null,
    ...
  }@args:
    let
      rustToolchain = mkWasmRustToolchain {
        targets = [ "wasm32-wasip1" ] ++ additionalTargets;
      };
      
      defaultBuildPhase = ''
        export CARGO_HOME=$TMPDIR/cargo
        cargo build --target wasm32-wasip1 --release
      '';
      
      defaultInstallPhase = ''
        mkdir -p $out/bin
        find target/wasm32-wasip1/release -name "*.wasm" -type f -exec cp {} $out/bin/ \;
      '';
    in
    pkgs.stdenv.mkDerivation (args // {
      inherit pname version src;
      
      nativeBuildInputs = [ rustToolchain ] ++ (args.nativeBuildInputs or []);
      
      buildPhase = if buildPhase != null then buildPhase else defaultBuildPhase;
      installPhase = if installPhase != null then installPhase else defaultInstallPhase;
      
      meta = (args.meta or {}) // {
        description = args.meta.description or "${pname} WASM package";
        platforms = lib.platforms.all;
      };
    });

  # Build a Rust WASM library (for FFI)
  mkWasmRustLibrary = args:
    mkWasmRustPackage (args // {
      buildPhase = ''
        export CARGO_HOME=$TMPDIR/cargo
        cargo build --target wasm32-wasip1 --release --lib
      '';
      installPhase = ''
        mkdir -p $out/lib
        find target/wasm32-wasip1/release -name "*.wasm" -type f -exec cp {} $out/lib/ \;
      '';
    });

in
{
  inherit mkWasmRustToolchain mkWasmRustPackage mkWasmRustLibrary;
}
