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
echo "Building wasm-demo-go-p2 for wasip2..."

GOOS=wasip2 GOARCH=wasm go build -o dist/wasm-demo-go-p2.wasm .

echo "✓ Built: dist/wasm-demo-go-p2.wasm"
ls -lh dist/wasm-demo-go-p2.wasm

echo ""
echo "To test:"
echo "  ./dist/wasm-demo-go-p2.wasm hello"
echo "  ./dist/wasm-demo-go-p2.wasm all-p2"
