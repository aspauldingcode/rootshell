#!/bin/bash
set -euo pipefail

# Build script for WASI Preview 2 Rust demo
# Requires Rust 1.82+ with wasm32-wasip2 target

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if wasm32-wasip2 target is installed
if ! rustup target list --installed | grep -q wasm32-wasip2; then
    echo "Installing wasm32-wasip2 target..."
    rustup target add wasm32-wasip2
fi

# Build for WASI P2
echo "Building wasm-demo-rust-p2 for wasm32-wasip2..."

cargo build --target wasm32-wasip2 --release

# Create dist directory
mkdir -p dist

# Copy the built component
cp target/wasm32-wasip2/release/wasm-demo-rust-p2.wasm dist/

echo "✓ Built: dist/wasm-demo-rust-p2.wasm"
ls -lh dist/wasm-demo-rust-p2.wasm

echo ""
echo "To test:"
echo "  ./dist/wasm-demo-rust-p2.wasm hello"
echo "  ./dist/wasm-demo-rust-p2.wasm all-p2"
