{
  description = "rootshell WASM demos - Nix flake for reproducible WASM compilation";

  nixConfig = {
    max-jobs = "auto";
    cores = 0;
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, rust-overlay, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs {
          inherit system overlays;
        };

        # Rust toolchain with WASM targets
        rustToolchain = pkgs.rust-bin.stable.latest.default.override {
          targets = [
            "wasm32-wasip1"      # WASI Preview 1 target
            "wasm32-unknown-unknown"  # For compatibility
          ];
        };

        # Common build inputs
        commonBuildInputs = with pkgs; [
          rustToolchain
          cargo
          rustc
        ];

        # Go toolchain for WASM (Go 1.21+)
        goToolchain = pkgs.go_1_22;

        # TinyGo for smaller WASM binaries
        tinygoToolchain = pkgs.tinygo;

        # Swift WASM SDK detection (requires external Swift 6.3+ with WASM SDK)
        # Note: This assumes swift is available in the environment
        # For full hermetic builds, would need to fetch Swift WASM SDK

        # Build the Rust WASM demo
        wasm-demo-rust = pkgs.stdenv.mkDerivation {
          pname = "wasm-demo-rust";
          version = "0.1.0";
          
          src = pkgs.lib.cleanSourceWith {
            src = ./wasm/rust;
            filter = path: type:
              let baseName = baseNameOf path;
              in baseName != "target" && baseName != "dist";
          };

          nativeBuildInputs = [ rustToolchain ];

          buildPhase = ''
            cargo build --target wasm32-wasip1 --release
          '';

          installPhase = ''
            mkdir -p $out/bin
            cp target/wasm32-wasip1/release/wasm-demo.wasm $out/bin/
          '';

          meta = with pkgs.lib; {
            description = "Rust WASM demo for rootshell runtime";
            license = licenses.mit;
            platforms = platforms.all;
          };
        };

        # Build the Go WASM demo (standard Go)
        wasm-demo-go = pkgs.stdenv.mkDerivation {
          pname = "wasm-demo-go";
          version = "0.1.0";
          
          src = pkgs.lib.cleanSourceWith {
            src = ./wasm/go;
            filter = path: type:
              let baseName = baseNameOf path;
              in baseName != "dist";
          };

          nativeBuildInputs = [ goToolchain ];

          buildPhase = ''
            export GOOS=wasip1
            export GOARCH=wasm
            go build -o wasm-demo-go.wasm .
          '';

          installPhase = ''
            mkdir -p $out/bin
            cp wasm-demo-go.wasm $out/bin/
          '';

          meta = with pkgs.lib; {
            description = "Go WASM demo for rootshell runtime";
            license = licenses.mit;
            platforms = platforms.all;
          };
        };

        # Build the Go WASM demo (TinyGo variant)
        wasm-demo-go-tinygo = pkgs.stdenv.mkDerivation {
          pname = "wasm-demo-go-tinygo";
          version = "0.1.0";
          
          src = pkgs.lib.cleanSourceWith {
            src = ./wasm/go;
            filter = path: type:
              let baseName = baseNameOf path;
              in baseName != "dist";
          };

          nativeBuildInputs = [ tinygoToolchain ];

          buildPhase = ''
            tinygo build -target=wasip1 -opt=z -o wasm-demo-go-tinygo.wasm .
          '';

          installPhase = ''
            mkdir -p $out/bin
            cp wasm-demo-go-tinygo.wasm $out/bin/
          '';

          meta = with pkgs.lib; {
            description = "Go TinyGo WASM demo for rootshell runtime";
            license = licenses.mit;
            platforms = platforms.all;
          };
        };

        # Build script for all WASM demos
        buildAll = pkgs.writeShellScriptBin "build-all-wasm" ''
          set -euo pipefail
          
          echo "Building all WASM demos..."
          
          echo "==> Building Rust demo..."
          nix build .#wasm-demo-rust
          
          echo "==> Building Go demo..."
          nix build .#wasm-demo-go
          
          echo "==> Building Go TinyGo demo..."
          nix build .#wasm-demo-go-tinygo
          
          echo ""
          echo "All builds complete!"
          echo "Rust:        $(du -h result-wasm-demo-rust/bin/wasm-demo.wasm | cut -f1)"
          echo "Go:          $(du -h result-wasm-demo-go/bin/wasm-demo-go.wasm | cut -f1)"
          echo "Go TinyGo:   $(du -h result-wasm-demo-go-tinygo/bin/wasm-demo-go-tinygo.wasm | cut -f1)"
        '';

      in
      {
        # Packages that can be built with `nix build`
        packages = {
          wasm-demo-rust = wasm-demo-rust;
          wasm-demo-go = wasm-demo-go;
          wasm-demo-go-tinygo = wasm-demo-go-tinygo;
          build-all = buildAll;
          default = wasm-demo-rust;
        };

        # Development shells
        devShells = {
          # Default shell with all toolchains
          default = pkgs.mkShell {
            name = "rootshell-wasm-dev";
            
            buildInputs = commonBuildInputs ++ [
              goToolchain
              tinygoToolchain
              pkgs.wasm-pack
              pkgs.wasmtime
              pkgs.wasm-tools
            ];

            shellHook = ''
              echo "rootshell WASM Development Environment"
              echo "======================================"
              echo ""
              echo "Available commands:"
              echo "  cd wasm/rust && cargo build --target wasm32-wasip1 --release"
              echo "  cd wasm/go && GOOS=wasip1 GOARCH=wasm go build"
              echo "  cd wasm/go && tinygo build -target=wasip1 -opt=z"
              echo ""
              echo "Nix builds:"
              echo "  nix build .#wasm-demo-rust"
              echo "  nix build .#wasm-demo-go"
              echo "  nix build .#wasm-demo-go-tinygo"
              echo "  nix build .#build-all"
              echo ""
              echo "Toolchains:"
              echo "  rustc:  $(rustc --version)"
              echo "  cargo:  $(cargo --version)"
              echo "  go:     $(go version)"
              echo "  tinygo: $(tinygo version)"
              echo ""
            '';
          };

          # Rust-only shell
          rust = pkgs.mkShell {
            name = "rootshell-wasm-rust";
            buildInputs = commonBuildInputs ++ [
              pkgs.wasm-pack
              pkgs.wasmtime
            ];
            
            shellHook = ''
              echo "Rust WASM environment loaded"
              echo "Build: cd wasm/rust && cargo build --target wasm32-wasip1 --release"
            '';
          };

          # Go-only shell
          go = pkgs.mkShell {
            name = "rootshell-wasm-go";
            buildInputs = [
              goToolchain
              tinygoToolchain
              pkgs.wasmtime
            ];
            
            shellHook = ''
              echo "Go WASM environment loaded"
              echo "Build: cd wasm/go && GOOS=wasip1 GOARCH=wasm go build"
              echo "TinyGo: cd wasm/go && tinygo build -target=wasip1 -opt=z"
            '';
          };

          # Swift shell (requires external Swift WASM SDK)
          swift = pkgs.mkShell {
            name = "rootshell-wasm-swift";
            buildInputs = [
              pkgs.wasmtime
            ];
            
            shellHook = ''
              echo "Swift WASM environment"
              echo "Note: Requires Swift 6.3+ with WASM SDK installed externally"
              echo "Install: swift sdk install <wasm-sdk-url>"
              echo "Build: cd wasm/swift && swift build --swift-sdk swift-6.3.2-RELEASE_wasm -c release"
            '';
          };
        };

        # Apps that can be run with `nix run`
        apps = {
          build-all = {
            type = "app";
            program = "${buildAll}/bin/build-all-wasm";
          };
        };

        # Formatter for Nix files
        formatter = pkgs.nixpkgs-fmt;
      }
    ) // {
      # Add overlays for use as a flake input in other projects
      overlays.default = final: prev: {
        rootshell-wasm-demo-rust = self.packages.${prev.system}.wasm-demo-rust;
        rootshell-wasm-demo-go = self.packages.${prev.system}.wasm-demo-go;
        rootshell-wasm-demo-go-tinygo = self.packages.${prev.system}.wasm-demo-go-tinygo;
      };

      # For importing into Wawona compositor or other Nix projects
      lib = {
        # Export build functions for reuse
        mkWasmRustPackage = { pkgs, src, pname, version ? "0.1.0" }: 
          pkgs.stdenv.mkDerivation {
            inherit pname version src;
            nativeBuildInputs = with pkgs; [
              (rust-bin.stable.latest.default.override {
                targets = [ "wasm32-wasip1" ];
              })
            ];
            buildPhase = ''
              cargo build --target wasm32-wasip1 --release
            '';
            installPhase = ''
              mkdir -p $out/bin
              cp target/wasm32-wasip1/release/*.wasm $out/bin/
            '';
          };
      };
    };
}
