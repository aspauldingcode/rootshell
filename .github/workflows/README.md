# GitHub Actions Workflows

This directory contains CI/CD workflows for the Rootshell WASM runtime implementations.

## Workflows

### WASI P2 Build & Test (`wasi-p2-test.yml`)

Tests all three WASI Preview 2 implementations:

- **Rust P2**: Builds with `wasm32-wasip2` target, validates component format
- **Go P2**: Builds with `GOOS=wasip2`, validates output
- **Swift P2**: Builds with Swift WASM SDK (skips if SDK not available)
- **Lint & Validate**: Checks shell scripts, documentation, and directory structure

**Triggers**: Push/PR to `main` or `cursor/**` branches affecting `wasm/` files

**Artifacts**: Built WASM components (retained for 7 days)

**Status Checks**:
- Binary size validation
- Component format validation via `wasm-tools`
- WIT extraction and verification
- ShellCheck for build scripts

### WASI P1 Build & Test (`wasi-p1-test.yml`)

Tests existing WASI Preview 1 implementations:

- **Rust P1**: Builds with `wasm32-wasip1` target
- **Go P1**: Builds with `GOOS=wasip1`
- **Swift P1**: Checks structure and build scripts

**Triggers**: Push/PR to `main` affecting `wasm/rust/`, `wasm/go/`, or `wasm/swift/` directories

### Documentation Check (`documentation.yml`)

Validates all documentation:

- **Link Checking**: Uses `markdown-link-check` to verify external links
- **Spelling**: Uses `cspell` with custom dictionary
- **Markdown Linting**: Uses `markdownlint-cli2` for consistency

**Triggers**: Push/PR affecting `**.md` files

**Configuration Files**:
- `markdown-link-check-config.json` - Link checker settings
- `cspell.json` - Custom dictionary with WASM/WASI terminology
- `.markdownlint.json` - Markdown linting rules

## CI Matrix

| Check | Rust P2 | Go P2 | Swift P2 | P1 Demos | Docs |
|-------|---------|-------|----------|----------|------|
| Build | ✅ | ✅ | ⚠️ | ✅ | N/A |
| Validate | ✅ | ✅ | ⚠️ | ✅ | ✅ |
| Artifacts | ✅ | ✅ | ⚠️ | ❌ | N/A |
| Size Check | ✅ | ✅ | ⚠️ | ❌ | N/A |

⚠️ Swift P2 builds are skipped if the wasm32-wasip2 SDK is not available in CI

## Running Locally

### Test P2 Builds
```bash
cd wasm
./test-p2.sh
```

### Check Shell Scripts
```bash
shellcheck wasm/**/*.sh
```

### Check Documentation Links
```bash
npm install -g markdown-link-check
markdown-link-check wasm/README.md
```

### Check Spelling
```bash
npm install -g cspell
cspell "**/*.md"
```

## Caching Strategy

- **Rust**: Caches `~/.cargo/` and `target/` directories
- **Go**: Uses Go's built-in module cache
- **Swift**: No caching (SDK installation required)

## Artifacts

Built WASM components are uploaded as artifacts:

- `wasm-demo-rust-p2.wasm` - Rust P2 component
- `wasm-demo-go-p2.wasm` - Go P2 component
- `wasm-demo-swift-p2.wasm` - Swift P2 component (if SDK available)

Artifacts are retained for 7 days and can be downloaded from workflow runs.

## Badge Status

Add these badges to your README:

```markdown
[![WASI P2 Tests](https://github.com/aspauldingcode/rootshell/actions/workflows/wasi-p2-test.yml/badge.svg)](https://github.com/aspauldingcode/rootshell/actions/workflows/wasi-p2-test.yml)
[![Documentation](https://github.com/aspauldingcode/rootshell/actions/workflows/documentation.yml/badge.svg)](https://github.com/aspauldingcode/rootshell/actions/workflows/documentation.yml)
```

## Troubleshooting

### Rust Build Fails
- Ensure Rust 1.82+ is installed
- Check `wasm32-wasip2` target is added: `rustup target list --installed`

### Go Build Fails
- Ensure Go 1.23+ is installed
- Verify `GOOS=wasip2` is supported: `go tool dist list | grep wasip2`

### Swift Build Skipped
- Swift WASM SDK requires manual installation
- See: https://book.swiftwasm.org/getting-started/setup.html
- This is expected in CI

### Documentation Check Fails
- Fix broken links or add to ignore patterns
- Add missing technical terms to `cspell.json`
- Run `markdownlint` locally to fix formatting
