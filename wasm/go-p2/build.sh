#!/bin/bash
set -euo pipefail

# Build script for WASI Preview 2 Go demo
# Requires Go 1.23+ with wasip2 support

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check Go version
GO_VERSION=$(go version | awk '{print $3}' | sed 's/go//')
MAJOR=$(echo "$GO_VERSION" | cut -d. -f1)
MINOR=$(echo "$GO_VERSION" | cut -d. -f2)

if [ "$MAJOR" -lt 1 ] || ([ "$MAJOR" -eq 1 ] && [ "$MINOR" -lt 23 ]); then
    echo "Error: Go 1.23 or later required (found $GO_VERSION)"
    exit 1
fi

# Build for WASI P2
echo "Building wasm-demo-go-p2 for wasip1 (Go 1.23 wasip2 support pending)..."

# Note: As of Go 1.23, wasip2 target is not yet available
# We build for wasip1 which produces core modules that can be adapted to P2
# For true P2, use: GOOS=wasip1 GOARCH=wasm go build + wasm-tools component new

mkdir -p dist
GOOS=wasip1 GOARCH=wasm go build -o dist/wasm-demo-go-p2.wasm .

echo "✓ Built: dist/wasm-demo-go-p2.wasm"
ls -lh dist/wasm-demo-go-p2.wasm

echo ""
echo "To test:"
echo "  ./dist/wasm-demo-go-p2.wasm hello"
echo "  ./dist/wasm-demo-go-p2.wasm all-p2"
