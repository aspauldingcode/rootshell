# Library functions for rootshell WASM builds
# These can be imported by other Nix flakes

{ pkgs, lib, rust-overlay }:

let
  wasmRust = import ../modules/wasm-rust.nix { inherit pkgs lib rust-overlay; };
  wasmGo = import ../modules/wasm-go.nix { inherit pkgs lib; };
  wasmSwift = import ../modules/wasm-swift.nix { inherit pkgs lib; };

in
{
  # Rust WASM builders
  inherit (wasmRust) mkWasmRustToolchain mkWasmRustPackage mkWasmRustLibrary;
  
  # Go WASM builders
  inherit (wasmGo) mkWasmGoPackage mkWasmTinyGoPackage;
  
  # Swift WASM builders
  inherit (wasmSwift) mkWasmSwiftPackage;
  
  # Utility function to build all WASM variants of a project
  mkAllWasmVariants = {
    pname,
    version ? "0.1.0",
    rustSrc ? null,
    goSrc ? null,
    swiftSrc ? null,
  }:
    let
      variants = {};
    in
    variants //
    (lib.optionalAttrs (rustSrc != null) {
      rust = wasmRust.mkWasmRustPackage {
        inherit pname version;
        src = rustSrc;
      };
    }) //
    (lib.optionalAttrs (goSrc != null) {
      go = wasmGo.mkWasmGoPackage {
        inherit pname version;
        src = goSrc;
      };
      go-tinygo = wasmGo.mkWasmTinyGoPackage {
        inherit pname version;
        src = goSrc;
      };
    }) //
    (lib.optionalAttrs (swiftSrc != null && pkgs.stdenv.isDarwin) {
      swift = wasmSwift.mkWasmSwiftPackage {
        inherit pname version;
        src = swiftSrc;
      };
    });
}
