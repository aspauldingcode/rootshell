# Nix module for building Go WASM packages
# Can be imported and used in other flakes

{ pkgs, lib }:

let
  # Build a Go WASM package with standard Go
  mkWasmGoPackage = {
    pname,
    version ? "0.1.0",
    src,
    goPackages ? [],
    buildPhase ? null,
    installPhase ? null,
    ...
  }@args:
    let
      defaultBuildPhase = ''
        export GOOS=wasip1
        export GOARCH=wasm
        export GOCACHE=$TMPDIR/go-cache
        export GOPATH=$TMPDIR/go
        go build -o ${pname}.wasm .
      '';
      
      defaultInstallPhase = ''
        mkdir -p $out/bin
        cp ${pname}.wasm $out/bin/
      '';
    in
    pkgs.stdenv.mkDerivation (args // {
      inherit pname version src;
      
      nativeBuildInputs = [ pkgs.go ] ++ (args.nativeBuildInputs or []);
      
      buildPhase = if buildPhase != null then buildPhase else defaultBuildPhase;
      installPhase = if installPhase != null then installPhase else defaultInstallPhase;
      
      meta = (args.meta or {}) // {
        description = args.meta.description or "${pname} Go WASM package";
        platforms = lib.platforms.all;
      };
    });

  # Build a Go WASM package with TinyGo (smaller binaries)
  mkWasmTinyGoPackage = {
    pname,
    version ? "0.1.0",
    src,
    optimizationLevel ? "z",  # z for size, s for speed
    buildPhase ? null,
    installPhase ? null,
    ...
  }@args:
    let
      defaultBuildPhase = ''
        export GOCACHE=$TMPDIR/go-cache
        tinygo build -target=wasip1 -opt=${optimizationLevel} -o ${pname}.wasm .
      '';
      
      defaultInstallPhase = ''
        mkdir -p $out/bin
        cp ${pname}.wasm $out/bin/
      '';
    in
    pkgs.stdenv.mkDerivation (args // {
      inherit pname version src;
      
      nativeBuildInputs = [ pkgs.tinygo ] ++ (args.nativeBuildInputs or []);
      
      buildPhase = if buildPhase != null then buildPhase else defaultBuildPhase;
      installPhase = if installPhase != null then installPhase else defaultInstallPhase;
      
      meta = (args.meta or {}) // {
        description = args.meta.description or "${pname} TinyGo WASM package";
        platforms = lib.platforms.all;
      };
    });

in
{
  inherit mkWasmGoPackage mkWasmTinyGoPackage;
}
