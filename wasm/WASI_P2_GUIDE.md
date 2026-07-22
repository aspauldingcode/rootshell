# WASI Preview 2 Support for Rootshell

This guide covers the WASI Preview 2 (WASI 0.2) implementation for rootshell's WASM runtime.

## Overview

WASI Preview 2 represents a major evolution from Preview 1, rebasing entirely on the WebAssembly Component Model and WIT (WebAssembly Interface Types). This enables:

- **Component Model architecture**: Language-agnostic composition with type-safe interfaces
- **Resource-based APIs**: Sockets, streams, and other resources are first-class types with explicit ownership
- **Async operations**: Split into `start-*` and `finish-*` phases with pollable resources
- **Modular worlds**: Separate interfaces for CLI, HTTP, sockets, filesystem, etc.
- **Capability-based security**: Explicit network handles and granular permissions

## Key Differences from WASI P1

| Feature | WASI P1 | WASI P2 |
|---------|---------|---------|
| **Architecture** | Flat imports, POSIX-like | Component Model, WIT-based |
| **Sockets** | Custom host ABI (`rootshell_socket_*`) | Standard `wasi:sockets/*` |
| **I/O** | Direct read/write syscalls | Stream resources (`input-stream`, `output-stream`) |
| **Async** | Synchronous blocking | `start-*/finish-*` pattern with `pollable` |
| **Network** | Implicit capability | Explicit `network` resource handle |
| **Target** | `wasm32-wasip1` | `wasm32-wasip2` |

## Component Model Basics

WASI P2 components are different from WASI P1 modules:

1. **Resources**: Opaque handles with methods (e.g., `tcp-socket`, `input-stream`)
2. **Results**: Tagged unions `result<T, error-code>` encoded as discriminant + payload
3. **Interfaces**: Grouped functions in WIT namespaces (e.g., `wasi:sockets/tcp@0.2.0`)
4. **Worlds**: Collections of imports/exports (e.g., `wasi:cli/command`)

## WASI P2 Socket APIs

### Creating Sockets

```wit
// TCP
create-tcp-socket: func(address-family: ip-address-family) -> result<tcp-socket, error-code>

// UDP
create-udp-socket: func(address-family: ip-address-family) -> result<udp-socket, error-code>
```

### TCP Operations

All TCP operations follow async patterns:

```wit
// Bind
tcp-socket.start-bind(network, local-address) -> result<_, error-code>
tcp-socket.finish-bind() -> result<_, error-code>

// Connect
tcp-socket.start-connect(network, remote-address) -> result<_, error-code>
tcp-socket.finish-connect() -> result<tuple<input-stream, output-stream>, error-code>

// Listen
tcp-socket.start-listen() -> result<_, error-code>
tcp-socket.finish-listen() -> result<_, error-code>

// Accept (immediate)
tcp-socket.accept() -> result<tuple<tcp-socket, input-stream, output-stream>, error-code>
```

### Polling

Use `pollable` resources to wait for async operations:

```wit
tcp-socket.subscribe() -> pollable
pollable.block()  // Blocks until ready
pollable.drop()   // Clean up
```

### Streams

I/O uses stream resources instead of direct send/recv:

```wit
output-stream.blocking-write-and-flush(data: list<u8>) -> result<_, error-code>
input-stream.blocking-read(len: u64) -> result<list<u8>, error-code>
```

### DNS Resolution

```wit
resolve-addresses(network, name: string) -> result<resolve-address-stream, error-code>
resolve-address-stream.resolve-next-address() -> result<option<ip-address>, error-code>
```

## Language Implementations

### Rust

Rust 1.82+ has tier-2 support for `wasm32-wasip2`:

```bash
rustup target add wasm32-wasip2
cargo build --target wasm32-wasip2 --release
```

Use the `wasi` crate (0.13+) for bindings:

```rust
use wasi::sockets::tcp_create_socket::create_tcp_socket;
use wasi::sockets::network::IpAddressFamily;
use wasi::sockets::instance_network::instance_network;

let network = instance_network();
let socket = create_tcp_socket(IpAddressFamily::Ipv4)?;
socket.start_connect(&network, remote_addr)?;
let pollable = socket.subscribe();
pollable.block();
let (input, output) = socket.finish_connect()?;
```

### Go

Go 1.23+ supports `GOOS=wasip2`:

```bash
GOOS=wasip2 GOARCH=wasm go build
```

Use `//go:wasmimport` directives:

```go
//go:wasmimport wasi:sockets/tcp-create-socket@0.2.0 create-tcp-socket
func createTcpSocket(addressFamily uint8) uint64

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.start-connect
func tcpSocketStartConnect(socket uint32, network uint32, addrPtr *byte, addrLen uint32) int32
```

### Swift

Swift 6.3+ with the wasm32-wasip2 SDK:

```bash
swift sdk install <wasm-sdk-bundle-url>
swift build --triple wasm32-unknown-wasip2 -c release
```

Use `@_extern(wasm, module:, name:)` attributes:

```swift
@_extern(wasm, module: "wasi:sockets/tcp-create-socket@0.2.0", name: "create-tcp-socket")
func createTcpSocket(_ addressFamily: UInt8) -> UInt64

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.start-connect")
func tcpSocketStartConnect(_ socket: TcpSocket, _ network: Network, 
                           _ addrPtr: UnsafePointer<UInt8>, _ addrLen: UInt32) -> Int32
```

## Demo Programs

Three reference implementations are provided:

| Demo | Language | Path | Build Command |
|------|----------|------|---------------|
| `wasm-demo-swift-p2` | Swift | `swift-p2/` | `./build.sh` |
| `wasm-demo-rust-p2` | Rust | `rust-p2/` | `./build.sh` |
| `wasm-demo-go-p2` | Go | `go-p2/` | `./build.sh` |

All three implement:

- `hello` - Basic argv/environ test
- `tcp-client-p2` - HTTP client over TCP
- `tcp-listen-p2` - TCP echo server
- `udp-*-p2` - UDP send/receive
- `dns-resolve-p2` - DNS resolution via `ip-name-lookup`
- `all-p2` - Run all non-interactive tests

## Running P2 Components

P2 components are `.wasm` files that conform to the Component Model:

```bash
# Copy to device
scp dist/wasm-demo-rust-p2.wasm user@device:~/

# Run on device (iOS/iPadOS local shell)
./wasm-demo-rust-p2.wasm hello
./wasm-demo-rust-p2.wasm tcp-client-p2 example.com 80
./wasm-demo-rust-p2.wasm all-p2
```

## Compatibility with WASI P1

Rootshell's runtime will support **both** WASI P1 and P2:

- **P1 modules**: Use custom `rootshell_socket_*` ABI (existing)
- **P2 components**: Use standard `wasi:sockets/*` WIT interfaces (new)

The runtime detects the WASM binary format:

- Module format (P1): Single-section binary with imports from `env` or `rootshell_socket`
- Component format (P2): Multi-section binary with WIT metadata

## Error Handling

P2 uses a standardized error enum:

```wit
enum error-code {
    unknown,
    access-denied,
    not-supported,
    invalid-argument,
    out-of-memory,
    timeout,
    concurrency-conflict,
    not-in-progress,
    would-block,
    invalid-state,
    new-socket-limit,
    address-not-bindable,
    address-in-use,
    remote-unreachable,
    connection-refused,
    connection-reset,
    connection-aborted,
    datagram-too-large,
    name-unresolvable,
    temporary-resolver-failure,
    permanent-resolver-failure
}
```

All fallible operations return `result<T, error-code>`.

## Resource Lifecycle

Resources must be explicitly dropped:

```rust
let socket = create_tcp_socket(...)?;
// Use socket
drop(socket);  // Or let it go out of scope

let (input, output) = socket.finish_connect()?;
// Use streams
drop(input);
drop(output);
```

Go and Swift have similar patterns using deferred cleanup.

## Network Capability

P2 requires an explicit `network` capability handle:

```rust
let network = instance_network();  // Get default network
socket.start_bind(&network, addr)?;
```

This enables fine-grained control over which network interfaces/VPNs a component can use.

## Limitations

- **TLS**: WASI P2 doesn't specify TLS yet. Use application-layer TLS libraries or rely on host capabilities
- **Raw sockets**: Not exposed in standard WASI P2
- **Socket options**: Limited compared to POSIX (no `SO_REUSEADDR`, `TCP_NODELAY`, etc.)
- **Multiplexing**: No `select`/`poll` equivalent; use threads/goroutines or async patterns

## Migration from P1

To migrate existing P1 code to P2:

1. **Change target**: `wasm32-wasip1` → `wasm32-wasip2`
2. **Update imports**: Replace `rootshell_socket_*` with `wasi:sockets/*`
3. **Split operations**: Single-call operations become `start-*` + `finish-*` pairs
4. **Add polling**: Insert `subscribe()` + `block()` between start/finish
5. **Use streams**: Replace `send`/`recv` with `output-stream`/`input-stream`
6. **Handle results**: All operations return `result<T, error-code>`

## References

- [WASI Preview 2 Specification](https://github.com/WebAssembly/WASI/blob/main/docs/Preview2.md)
- [WASI Sockets Proposal](https://github.com/WebAssembly/wasi-sockets)
- [Component Model](https://component-model.bytecodealliance.org/)
- [WIT IDL](https://github.com/WebAssembly/component-model/blob/main/design/mvp/WIT.md)
- [Rust wasm32-wasip2 docs](https://blog.rust-lang.org/2024/11/26/wasip2-tier-2/)
