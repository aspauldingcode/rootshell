# Nix Flake Build System for rootshell WASM

This repository includes a complete Nix flake configuration for reproducible, hermetic builds of all WASM demos (Rust, Go, TinyGo, and Swift).

## Why Nix?

- **Hermetic Builds**: Every dependency is pinned to exact versions in `flake.lock`
- **Zero-Config Environments**: Running `nix develop` automatically sets up all required toolchains
- **Reproducible**: If it builds on CI, it will build on your machine
- **Composable**: Can be imported into other Nix projects like the Wawona compositor

## Quick Start

### Prerequisites

1. Install Nix with flakes enabled:
```bash
sh <(curl -L https://nixos.org/nix/install) --daemon
# Enable flakes
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

2. (Optional) Install direnv for automatic environment loading:
```bash
# macOS
brew install direnv

# Linux
curl -sfL https://direnv.net/install.sh | bash
```

Add to your shell rc file:
```bash
eval "$(direnv hook bash)"  # or zsh, fish, etc.
```

### Building WASM Demos

#### Using Nix Build (Recommended)

Build individual demos:
```bash
# Rust demo
nix build .#wasm-demo-rust
./result/bin/wasm-demo.wasm

# Go demo (standard)
nix build .#wasm-demo-go
./result/bin/wasm-demo-go.wasm

# Go demo (TinyGo - smaller binary)
nix build .#wasm-demo-go-tinygo
./result/bin/wasm-demo-go-tinygo.wasm

# Build all at once
nix run .#build-all
```

#### Using Development Shell

Enter the development environment:
```bash
nix develop
# Or with direnv: just cd into the directory after running `direnv allow`
```

Then build manually:
```bash
# Rust
cd wasm/rust
cargo build --target wasm32-wasip1 --release

# Go
cd wasm/go
GOOS=wasip1 GOARCH=wasm go build

# Go with TinyGo
cd wasm/go
tinygo build -target=wasip1 -opt=z

# Swift (requires Swift 6.3+ WASM SDK)
cd wasm/swift
swift build --swift-sdk swift-6.3.2-RELEASE_wasm -c release
```

### Specialized Development Shells

```bash
# Rust-only environment
nix develop .#rust

# Go-only environment
nix develop .#go

# Swift-only environment
nix develop .#swift
```

## Using as a Flake Input

To use these WASM demos in another Nix project (e.g., Wawona compositor):

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    rootshell-wasm.url = "github:kitknox/rootshell";
    rootshell-wasm.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, rootshell-wasm }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ rootshell-wasm.overlays.default ];
      };
    in {
      packages.${system}.default = pkgs.stdenv.mkDerivation {
        name = "my-app";
        buildInputs = [
          pkgs.rootshell-wasm-demo-rust
          pkgs.rootshell-wasm-demo-go
        ];
      };
    };
}
```

## Flake Outputs

### Packages
- `wasm-demo-rust` - Rust WASM demo binary
- `wasm-demo-go` - Go WASM demo binary (standard Go)
- `wasm-demo-go-tinygo` - Go WASM demo binary (TinyGo)
- `build-all` - Script to build all demos
- `default` - Alias for `wasm-demo-rust`

### Development Shells
- `default` - Full environment with all toolchains
- `rust` - Rust-only environment
- `go` - Go + TinyGo environment
- `swift` - Swift WASM environment

### Apps
- `build-all` - Run with `nix run .#build-all`

### Overlays
- `default` - Overlay providing all WASM demo packages

### Library Functions
- `lib.mkWasmRustPackage` - Helper function to build Rust WASM packages

## Continuous Integration

Example GitHub Actions workflow:

```yaml
name: Build WASM

on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: cachix/install-nix-action@v25
        with:
          extra_nix_config: |
            experimental-features = nix-command flakes
      - uses: cachix/cachix-action@v14
        with:
          name: my-cache
          authToken: '${{ secrets.CACHIX_AUTH_TOKEN }}'
      - run: nix flake check
      - run: nix build .#wasm-demo-rust
      - run: nix build .#wasm-demo-go
      - run: nix build .#wasm-demo-go-tinygo
```

## Caching Behavior

- **Changing Rust source**: Rebuilds only the modified crate
- **Changing Go source**: Rebuilds only the Go binary
- **Updating dependencies**: Only affected packages rebuild
- **Nix store**: All builds are cached in `/nix/store`

## Toolchain Versions

All toolchains are pinned via `flake.lock`:
- Rust: Latest stable with `wasm32-wasip1` target
- Go: 1.22+
- TinyGo: Latest stable
- Swift: Requires external WASM SDK (6.3+)

Update with:
```bash
nix flake update
```

## Comparison to Traditional Builds

| Feature | Traditional | Nix Flake |
|---------|------------|-----------|
| Reproducibility | ❌ System-dependent | ✅ Hermetic |
| Setup time | 10-30 min manual | < 1 min automatic |
| Caching | Manual | Built-in |
| Cross-platform | Hard | Easy |
| CI/CD | Complex | Simple |
| Importable | No | Yes |

## Advanced Usage

### Cross-compilation

The flake supports building for different systems:

```bash
# Build for Linux on macOS
nix build .#wasm-demo-rust --system x86_64-linux

# Build for macOS on Linux (requires remote builder)
nix build .#wasm-demo-rust --system aarch64-darwin
```

### Custom Binary Cache

Set up your own binary cache with Cachix:

```bash
cachix use your-cache-name
nix build .#wasm-demo-rust
cachix push your-cache-name ./result
```

### Development with nix-output-monitor

For better build output:

```bash
nom build .#wasm-demo-rust
```

## Troubleshooting

### "experimental-features" error
Enable flakes in your Nix configuration:
```bash
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

### Swift WASM SDK not found
Install the Swift WASM SDK separately:
```bash
swift sdk install https://download.swift.org/swift-6.3.2-release/wasm-sdk/swift-6.3.2-RELEASE-wasm-sdk-artifacts.artifactbundle.zip
```

### Slow first build
The first build downloads and caches all dependencies. Subsequent builds are much faster.

### direnv not working
Run `direnv allow` in the project directory after initial setup.

## Resources

- [Nix Flakes Documentation](https://nixos.org/manual/nix/stable/command-ref/new-cli/nix3-flake.html)
- [Rust WASM Book](https://rustwasm.github.io/docs/book/)
- [Go WASM Documentation](https://github.com/golang/go/wiki/WebAssembly)
- [TinyGo WASM](https://tinygo.org/docs/guides/webassembly/)
- [Swift WASM](https://swiftwasm.org/)
- [Wawona Compositor](https://github.com/Wawona/Wawona)
