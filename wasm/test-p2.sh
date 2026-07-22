#!/bin/bash
set -euo pipefail

# Test script for WASI P2 implementations
# Validates that all three demo implementations build correctly

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=========================================="
echo "WASI Preview 2 Build Test"
echo "=========================================="
echo ""

FAILED=0
SUCCEEDED=0

# Test Rust P2
echo "=== Testing Rust P2 (rust-p2/) ==="
if [ -d rust-p2 ]; then
    cd rust-p2
    
    # Check if Rust and wasm32-wasip2 target are available
    if ! command -v rustc &> /dev/null; then
        echo "⚠️  Rust not installed, skipping"
        cd ..
    elif ! rustup target list --installed | grep -q wasm32-wasip2; then
        echo "⚠️  wasm32-wasip2 target not installed"
        echo "    Run: rustup target add wasm32-wasip2"
        cd ..
        ((FAILED++))
    else
        if ./build.sh; then
            echo "✓ Rust P2 build successful"
            ((SUCCEEDED++))
        else
            echo "✗ Rust P2 build failed"
            ((FAILED++))
        fi
        cd ..
    fi
else
    echo "⚠️  rust-p2/ directory not found"
    ((FAILED++))
fi

echo ""

# Test Go P2
echo "=== Testing Go P2 (go-p2/) ==="
if [ -d go-p2 ]; then
    cd go-p2
    
    if ! command -v go &> /dev/null; then
        echo "⚠️  Go not installed, skipping"
        cd ..
    else
        GO_VERSION=$(go version | awk '{print $3}' | sed 's/go//')
        MAJOR=$(echo "$GO_VERSION" | cut -d. -f1)
        MINOR=$(echo "$GO_VERSION" | cut -d. -f2)
        
        if [ "$MAJOR" -lt 1 ] || ([ "$MAJOR" -eq 1 ] && [ "$MINOR" -lt 23 ]); then
            echo "⚠️  Go 1.23+ required (found $GO_VERSION)"
            cd ..
            ((FAILED++))
        else
            if ./build.sh; then
                echo "✓ Go P2 build successful"
                ((SUCCEEDED++))
            else
                echo "✗ Go P2 build failed"
                ((FAILED++))
            fi
            cd ..
        fi
    fi
else
    echo "⚠️  go-p2/ directory not found"
    ((FAILED++))
fi

echo ""

# Test Swift P2
echo "=== Testing Swift P2 (swift-p2/) ==="
if [ -d swift-p2 ]; then
    cd swift-p2
    
    if ! command -v swift &> /dev/null; then
        echo "⚠️  Swift not installed, skipping"
        cd ..
    elif ! swift sdk list 2>/dev/null | grep -q wasm32-wasip2; then
        echo "⚠️  wasm32-wasip2 SDK not installed"
        echo "    Install from: https://book.swiftwasm.org/getting-started/setup.html"
        cd ..
        ((FAILED++))
    else
        if ./build.sh; then
            echo "✓ Swift P2 build successful"
            ((SUCCEEDED++))
        else
            echo "✗ Swift P2 build failed"
            ((FAILED++))
        fi
        cd ..
    fi
else
    echo "⚠️  swift-p2/ directory not found"
    ((FAILED++))
fi

echo ""
echo "=========================================="
echo "Summary"
echo "=========================================="
echo "Succeeded: $SUCCEEDED"
echo "Failed: $FAILED"
echo ""

if [ $FAILED -eq 0 ] && [ $SUCCEEDED -gt 0 ]; then
    echo "✓ All available P2 implementations built successfully!"
    echo ""
    echo "To test the components:"
    echo "  1. Copy .wasm files from dist/ directories to your iOS device"
    echo "  2. Run from rootshell local shell:"
    echo "     ./wasm-demo-rust-p2.wasm hello"
    echo "     ./wasm-demo-go-p2.wasm all-p2"
    echo "     ./wasm-demo-swift-p2.wasm tcp-client-p2 example.com 80"
    exit 0
else
    echo "✗ Some builds failed or no builds succeeded"
    exit 1
fi
