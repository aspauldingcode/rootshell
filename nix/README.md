# Nix Modules for WASM Compilation

This directory contains reusable Nix modules for building WASM binaries from Rust, Go, and Swift.

## Structure

```
nix/
├── modules/
│   ├── wasm-rust.nix    # Rust → WASM builders
│   ├── wasm-go.nix      # Go/TinyGo → WASM builders
│   └── wasm-swift.nix   # Swift → WASM builders
└── lib/
    └── default.nix      # Combined library exports
```

## Usage in External Flakes

### Import the library

```nix
{
  inputs = {
    rootshell-wasm.url = "github:kitknox/rootshell";
    rootshell-wasm.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, rootshell-wasm }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      wasmLib = rootshell-wasm.lib;
    in {
      packages.${system} = {
        # Build a Rust WASM package
        my-rust-wasm = wasmLib.mkWasmRustPackage {
          pname = "my-tool";
          version = "1.0.0";
          src = ./my-rust-src;
        };

        # Build a Go WASM package
        my-go-wasm = wasmLib.mkWasmGoPackage {
          pname = "my-tool";
          version = "1.0.0";
          src = ./my-go-src;
        };

        # Build with TinyGo for smaller size
        my-go-wasm-tiny = wasmLib.mkWasmTinyGoPackage {
          pname = "my-tool";
          version = "1.0.0";
          src = ./my-go-src;
          optimizationLevel = "z";  # or "s"
        };

        # Build all variants at once
        all-variants = wasmLib.mkAllWasmVariants {
          pname = "my-tool";
          version = "1.0.0";
          rustSrc = ./rust-src;
          goSrc = ./go-src;
          swiftSrc = ./swift-src;
        };
      };
    };
}
```

## API Reference

### Rust Builders (`wasm-rust.nix`)

#### `mkWasmRustToolchain`
Creates a Rust toolchain with WASM support.

```nix
toolchain = mkWasmRustToolchain {
  targets = [ "wasm32-wasip1" "wasm32-unknown-unknown" ];
}
```

#### `mkWasmRustPackage`
Builds a Rust WASM binary.

```nix
package = mkWasmRustPackage {
  pname = "my-app";
  version = "1.0.0";
  src = ./src;
  additionalTargets = [];  # Optional extra Rust targets
  buildPhase = null;       # Optional custom build
  installPhase = null;     # Optional custom install
}
```

#### `mkWasmRustLibrary`
Builds a Rust WASM library (`.wasm` in `lib/` instead of `bin/`).

```nix
library = mkWasmRustLibrary {
  pname = "my-lib";
  version = "1.0.0";
  src = ./src;
}
```

### Go Builders (`wasm-go.nix`)

#### `mkWasmGoPackage`
Builds a Go WASM binary with standard Go compiler.

```nix
package = mkWasmGoPackage {
  pname = "my-app";
  version = "1.0.0";
  src = ./src;
  goPackages = [];  # Optional Go package dependencies
}
```

#### `mkWasmTinyGoPackage`
Builds a Go WASM binary with TinyGo (smaller output).

```nix
package = mkWasmTinyGoPackage {
  pname = "my-app";
  version = "1.0.0";
  src = ./src;
  optimizationLevel = "z";  # "z" for size, "s" for speed
}
```

### Swift Builders (`wasm-swift.nix`)

#### `mkWasmSwiftPackage`
Builds a Swift WASM binary (requires Swift 6.3+ with WASM SDK).

```nix
package = mkWasmSwiftPackage {
  pname = "my-app";
  version = "1.0.0";
  src = ./src;
  swiftSDK = "swift-6.3.2-RELEASE_wasm";
}
```

### Combined Library (`lib/default.nix`)

#### `mkAllWasmVariants`
Builds all available WASM variants of a project.

```nix
variants = mkAllWasmVariants {
  pname = "my-tool";
  version = "1.0.0";
  rustSrc = ./rust;   # Optional
  goSrc = ./go;       # Optional
  swiftSrc = ./swift; # Optional (macOS only)
}

# Access variants:
# variants.rust
# variants.go
# variants.go-tinygo
# variants.swift (if on macOS)
```

## Integration with Wawona Compositor

The rootshell WASM flake is designed to be imported into the Wawona compositor or any other Nix-based project:

```nix
# In Wawona's flake.nix
{
  inputs = {
    rootshell-wasm.url = "github:kitknox/rootshell";
    rootshell-wasm.inputs.nixpkgs.follows = "nixpkgs";
    rootshell-wasm.inputs.rust-overlay.follows = "rust-overlay";
  };

  outputs = { self, nixpkgs, rust-overlay, rootshell-wasm, ... }: {
    packages.x86_64-linux = {
      # Use rootshell WASM demos in Wawona
      wawona-with-wasm = pkgs.stdenv.mkDerivation {
        name = "wawona-compositor";
        buildInputs = [
          rootshell-wasm.packages.x86_64-linux.wasm-demo-rust
          rootshell-wasm.packages.x86_64-linux.wasm-demo-go
        ];
      };
    };
  };
}
```

## Examples

See the main `flake.nix` for complete working examples of all builders.

## Contributing

When adding new WASM language support:

1. Create a new module in `nix/modules/wasm-<lang>.nix`
2. Export builder functions following the naming pattern `mkWasm<Lang>Package`
3. Update `nix/lib/default.nix` to export the new builders
4. Add examples to this README
5. Update the main `flake.nix` with a demo package
