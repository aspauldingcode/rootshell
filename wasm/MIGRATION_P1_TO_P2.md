# Migration Guide: WASI P1 to P2

This guide helps you migrate existing WASI Preview 1 code to WASI Preview 2.

## Quick Comparison

| Aspect | WASI P1 | WASI P2 |
|--------|---------|---------|
| **Target** | `wasm32-wasip1` | `wasm32-wasip2` |
| **Binary Format** | Core module | Component |
| **Interface Definition** | Flat imports | WIT (Component Model) |
| **Sockets** | `rootshell_socket_*` ABI | `wasi:sockets/*` |
| **I/O** | `send`/`recv` functions | `input-stream`/`output-stream` resources |
| **Async** | Blocking calls | `start-*/finish-*` + `pollable` |
| **Error Handling** | Errno integers | `result<T, error-code>` enum |

## Step-by-Step Migration

### 1. Change Build Target

**Rust:**
```bash
# Old
cargo build --target wasm32-wasip1 --release

# New
rustup target add wasm32-wasip2
cargo build --target wasm32-wasip2 --release
```

**Go:**
```bash
# Old
GOOS=wasip1 GOARCH=wasm go build

# New (Go 1.23+)
GOOS=wasip2 GOARCH=wasm go build
```

**Swift:**
```bash
# Old
swift build --triple wasm32-unknown-wasi -c release

# New
swift sdk install <wasm32-wasip2-sdk>
swift build --triple wasm32-unknown-wasip2 -c release
```

### 2. Update Dependencies

**Rust:**
```toml
# Cargo.toml
[dependencies]
# Old: wasi = "0.11"
wasi = "0.13"  # WASI 0.2 bindings
```

**Go:**
Go 1.23+ has built-in P2 support, no external dependencies needed.

**Swift:**
No external dependencies needed, use `@_extern` attributes.

### 3. Socket Creation

#### Old (P1):
```rust
// Rust P1
extern "C" {
    fn rootshell_socket_socket(domain: i32, type_: i32, fd_out: *mut i32) -> i32;
}

let mut fd = -1;
let errno = unsafe { rootshell_socket_socket(AF_INET, SOCK_STREAM, &mut fd) };
```

```go
// Go P1
//go:wasmimport rootshell_socket rootshell_socket_socket
func rootshellSocketSocket(domain int32, type_ int32, fdOut *int32) int32

var fd int32
errno := rootshellSocketSocket(AF_INET, SOCK_STREAM, &fd)
```

#### New (P2):
```rust
// Rust P2
use wasi::sockets::tcp_create_socket::create_tcp_socket;
use wasi::sockets::network::IpAddressFamily;

let socket = create_tcp_socket(IpAddressFamily::Ipv4)?;
// socket is a resource handle, not a file descriptor
```

```go
// Go P2
//go:wasmimport wasi:sockets/tcp-create-socket@0.2.0 create-tcp-socket
func createTcpSocket(addressFamily uint8) uint64

socketResult := createTcpSocket(0) // IPv4
socket, ok := decodeResult(socketResult)
```

### 4. TCP Connect

#### Old (P1):
```rust
// Rust P1 - single blocking call
let host = "example.com";
let port: u16 = 80;
let host_bytes = host.as_bytes();

unsafe {
    rootshell_socket_connect_host(fd, host_bytes.as_ptr(), host_bytes.len() as i32, port as u32)
};

// Now you can send/recv directly
```

#### New (P2):
```rust
// Rust P2 - async pattern with polling
use wasi::sockets::instance_network::instance_network;
use wasi::sockets::network::{IpAddress, IpSocketAddress, Ipv4Address};

let network = instance_network();

let remote_addr = IpSocketAddress {
    address: IpAddress::Ipv4(Ipv4Address([93, 184, 216, 34])),  // example.com
    port: 80,
};

// Start the async connect
socket.start_connect(&network, remote_addr)?;

// Wait for completion
let pollable = socket.subscribe();
pollable.block();

// Finish connect, get streams
let (input_stream, output_stream) = socket.finish_connect()?;
```

### 5. Sending Data

#### Old (P1):
```rust
// Rust P1
let request = b"GET / HTTP/1.0\r\n\r\n";
let mut sent: u32 = 0;
unsafe {
    rootshell_socket_send(fd, request.as_ptr(), request.len() as i32, &mut sent)
};
```

#### New (P2):
```rust
// Rust P2
let request = b"GET / HTTP/1.0\r\n\r\n";
output_stream.blocking_write_and_flush(request)?;
```

### 6. Receiving Data

#### Old (P1):
```rust
// Rust P1
let mut buffer = vec![0u8; 4096];
let mut received: u32 = 0;
let errno = unsafe {
    rootshell_socket_recv(fd, buffer.as_mut_ptr(), buffer.len() as i32, &mut received)
};

if errno == 0 {
    let data = &buffer[..received as usize];
    // process data
}
```

#### New (P2):
```rust
// Rust P2
let data = input_stream.blocking_read(4096)?;
// data is Vec<u8>, already sized correctly
```

### 7. TCP Listen/Accept

#### Old (P1):
```rust
// Rust P1
let mut listen_fd = -1;
unsafe {
    rootshell_socket_socket(AF_INET, SOCK_STREAM, &mut listen_fd);
    
    // Bind
    let addr = make_sockaddr_in("0.0.0.0", 8080);
    rootshell_socket_bind(listen_fd, addr.as_ptr(), addr.len() as i32);
    
    // Listen
    rootshell_socket_listen(listen_fd, 128);
    
    // Accept
    let mut client_fd = -1;
    rootshell_socket_accept(listen_fd, &mut client_fd);
}
```

#### New (P2):
```rust
// Rust P2
let network = instance_network();
let socket = create_tcp_socket(IpAddressFamily::Ipv4)?;

let local_addr = IpSocketAddress {
    address: IpAddress::Ipv4(Ipv4Address([0, 0, 0, 0])),
    port: 8080,
};

// Async bind
socket.start_bind(&network, local_addr)?;
socket.subscribe().block();
socket.finish_bind()?;

// Async listen
socket.start_listen()?;
socket.subscribe().block();
socket.finish_listen()?;

// Accept (synchronous)
let (client_socket, input_stream, output_stream) = socket.accept()?;
```

### 8. UDP Operations

#### Old (P1):
```rust
// Rust P1
let mut fd = -1;
unsafe {
    rootshell_socket_socket(AF_INET, SOCK_DGRAM, &mut fd);
    
    // Bind
    let local_addr = make_sockaddr_in("0.0.0.0", 9999);
    rootshell_socket_bind(fd, local_addr.as_ptr(), local_addr.len() as i32);
    
    // Send
    let data = b"hello";
    let remote_addr = make_sockaddr_in("8.8.8.8", 53);
    let mut sent = 0;
    rootshell_socket_sendto(fd, data.as_ptr(), data.len() as i32,
                           remote_addr.as_ptr(), remote_addr.len() as i32, &mut sent);
    
    // Receive
    let mut buffer = vec![0u8; 1500];
    let mut peer_addr = vec![0u8; 32];
    let mut peer_len = peer_addr.len() as i32;
    let mut received = 0;
    rootshell_socket_recvfrom(fd, buffer.as_mut_ptr(), buffer.len() as i32,
                             peer_addr.as_mut_ptr(), &mut peer_len, &mut received);
}
```

#### New (P2):
```rust
// Rust P2
use wasi::sockets::udp_create_socket::create_udp_socket;

let network = instance_network();
let socket = create_udp_socket(IpAddressFamily::Ipv4)?;

// Bind
let local_addr = IpSocketAddress {
    address: IpAddress::Ipv4(Ipv4Address([0, 0, 0, 0])),
    port: 9999,
};
socket.start_bind(&network, local_addr)?;
socket.subscribe().block();
socket.finish_bind()?;

// Send
let remote_addr = IpSocketAddress {
    address: IpAddress::Ipv4(Ipv4Address([8, 8, 8, 8])),
    port: 53,
};
let datagram = wasi::sockets::udp::OutgoingDatagram {
    data: b"hello".to_vec(),
    remote_address: Some(remote_addr),
};
socket.send(&[datagram])?;

// Receive
let datagrams = socket.receive(1)?;
for datagram in datagrams {
    println!("Received from {:?}: {:?}", datagram.remote_address, datagram.data);
}
```

### 9. DNS Resolution

#### Old (P1):
```rust
// Rust P1 - manual or use connect_host
unsafe {
    // Option 1: Use connect_host which does DNS internally
    rootshell_socket_connect_host(fd, "example.com".as_ptr(), 11, 80);
    
    // Option 2: Explicit resolution
    let mut out_buf = vec![0u8; 64];
    let mut count = 0;
    rootshell_socket_resolve_v4("example.com".as_ptr(), 11, 
                               out_buf.as_mut_ptr(), 64, &mut count);
}
```

#### New (P2):
```rust
// Rust P2
use wasi::sockets::ip_name_lookup::resolve_addresses;

let network = instance_network();
let stream = resolve_addresses(&network, "example.com")?;

stream.subscribe().block();

while let Some(addr) = stream.resolve_next_address()? {
    println!("Resolved: {:?}", addr);
}
```

### 10. Error Handling

#### Old (P1):
```rust
// Rust P1 - errno codes
let errno = unsafe { some_socket_call() };
if errno != 0 {
    match errno {
        8 => eprintln!("EBADF"),
        14 => eprintln!("ECONNREFUSED"),
        _ => eprintln!("Error: {}", errno),
    }
}
```

#### New (P2):
```rust
// Rust P2 - Result types
match socket.start_connect(&network, addr) {
    Ok(_) => {
        // Success
    }
    Err(wasi::sockets::network::ErrorCode::ConnectionRefused) => {
        eprintln!("Connection refused");
    }
    Err(wasi::sockets::network::ErrorCode::Timeout) => {
        eprintln!("Connection timeout");
    }
    Err(e) => {
        eprintln!("Error: {:?}", e);
    }
}
```

### 11. Resource Cleanup

#### Old (P1):
```rust
// Rust P1 - explicit close
unsafe {
    rootshell_socket_close(fd);
}
```

#### New (P2):
```rust
// Rust P2 - automatic via Drop, or explicit
drop(socket);          // Calls [method]tcp-socket.drop
drop(input_stream);    // Calls [method]input-stream.drop
drop(output_stream);   // Calls [method]output-stream.drop

// Or let them go out of scope naturally
```

## Common Patterns

### Pattern: Simple HTTP GET

**P1:**
```rust
let mut fd = -1;
unsafe {
    rootshell_socket_socket(AF_INET, SOCK_STREAM, &mut fd);
    rootshell_socket_connect_host(fd, "example.com".as_ptr(), 11, 80);
    
    let req = b"GET / HTTP/1.0\r\n\r\n";
    let mut sent = 0;
    rootshell_socket_send(fd, req.as_ptr(), req.len() as i32, &mut sent);
    
    let mut buf = vec![0u8; 4096];
    let mut received = 0;
    rootshell_socket_recv(fd, buf.as_mut_ptr(), buf.len() as i32, &mut received);
    
    rootshell_socket_close(fd);
}
```

**P2:**
```rust
let network = instance_network();
let socket = create_tcp_socket(IpAddressFamily::Ipv4)?;

socket.start_connect(&network, remote_addr)?;
socket.subscribe().block();
let (input, output) = socket.finish_connect()?;

output.blocking_write_and_flush(b"GET / HTTP/1.0\r\n\r\n")?;
let response = input.blocking_read(4096)?;

// Resources dropped automatically
```

### Pattern: Echo Server

**P1:**
```rust
let mut listen_fd = -1;
unsafe {
    rootshell_socket_socket(AF_INET, SOCK_STREAM, &mut listen_fd);
    // bind, listen...
    
    let mut client_fd = -1;
    rootshell_socket_accept(listen_fd, &mut client_fd);
    
    let mut buf = vec![0u8; 1024];
    let mut received = 0;
    rootshell_socket_recv(client_fd, buf.as_mut_ptr(), buf.len() as i32, &mut received);
    
    let mut sent = 0;
    rootshell_socket_send(client_fd, buf.as_ptr(), received as i32, &mut sent);
    
    rootshell_socket_close(client_fd);
    rootshell_socket_close(listen_fd);
}
```

**P2:**
```rust
let network = instance_network();
let socket = create_tcp_socket(IpAddressFamily::Ipv4)?;

// bind + listen...

let (client, input, output) = socket.accept()?;
let data = input.blocking_read(1024)?;
output.blocking_write_and_flush(&data)?;

// Resources dropped automatically
```

## Key Takeaways

1. **Async by default**: P2 operations are split into start/finish phases with explicit polling
2. **Type safety**: Resources are opaque handles with type-safe operations
3. **Error handling**: Use Rust `Result` types instead of numeric errnos
4. **Streams not buffers**: I/O uses stream resources, not raw send/recv
5. **Explicit capabilities**: Network access requires a `network` resource handle
6. **Automatic cleanup**: Resources implement Drop/finalizers

## Compatibility

Both P1 and P2 will be supported by rootshell:

- Existing P1 `.wasm` modules continue to work
- New P2 `.wasm` components use standard WASI interfaces
- No migration required unless you want P2 features

## Further Reading

- [WASI_P2_GUIDE.md](WASI_P2_GUIDE.md) - Complete P2 reference
- [Component Model](https://component-model.bytecodealliance.org/)
- [WASI Sockets Proposal](https://github.com/WebAssembly/wasi-sockets)
