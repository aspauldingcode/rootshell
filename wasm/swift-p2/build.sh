#!/bin/bash
set -euo pipefail

# Build script for WASI Preview 2 Swift demo
# Requires Swift 6.3+ with wasm32-wasip2 support

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if Swift supports wasm32-wasip2
if ! swift sdk list 2>/dev/null | grep -q wasm32-wasip2; then
    echo "Error: wasm32-wasip2 SDK not installed"
    echo "Install with: swift sdk install <wasm-sdk-url>"
    echo "See: https://book.swiftwasm.org/getting-started/setup.html"
    exit 1
fi

# Build for WASI P2
echo "Building wasm-demo-swift-p2 for wasm32-wasip2..."

swift build \
    --triple wasm32-unknown-wasip2 \
    -c release \
    --static-swift-stdlib

# Create dist directory
mkdir -p dist

# The output is a .wasm component (not a module)
if [ -f ".build/release/wasm-demo-swift-p2.wasm" ]; then
    cp .build/release/wasm-demo-swift-p2.wasm dist/
    echo "✓ Built: dist/wasm-demo-swift-p2.wasm"
    ls -lh dist/wasm-demo-swift-p2.wasm
else
    echo "Error: Build artifact not found"
    exit 1
fi

echo ""
echo "To test:"
echo "  ./dist/wasm-demo-swift-p2.wasm hello"
echo "  ./dist/wasm-demo-swift-p2.wasm all-p2"
