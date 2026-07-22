# Nix module for building Swift WASM packages
# Note: Requires Swift 6.3+ with WASM SDK installed externally

{ pkgs, lib }:

let
  # Build a Swift WASM package
  mkWasmSwiftPackage = {
    pname,
    version ? "0.1.0",
    src,
    swiftSDK ? "swift-6.3.2-RELEASE_wasm",
    buildPhase ? null,
    installPhase ? null,
    ...
  }@args:
    let
      defaultBuildPhase = ''
        swift build --swift-sdk ${swiftSDK} -c release
      '';
      
      defaultInstallPhase = ''
        mkdir -p $out/bin
        find .build/release -name "*.wasm" -type f -exec cp {} $out/bin/ \;
      '';
    in
    pkgs.stdenv.mkDerivation (args // {
      inherit pname version src;
      
      nativeBuildInputs = (args.nativeBuildInputs or []);
      
      buildPhase = if buildPhase != null then buildPhase else defaultBuildPhase;
      installPhase = if installPhase != null then installPhase else defaultInstallPhase;
      
      meta = (args.meta or {}) // {
        description = args.meta.description or "${pname} Swift WASM package";
        platforms = lib.platforms.darwin;  # Swift WASM SDK primarily works on macOS
      };
    });

in
{
  inherit mkWasmSwiftPackage;
}
