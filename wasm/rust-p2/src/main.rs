// WASI Preview 2 demo for rootshell - Rust edition
// Uses the wasi crate for WASI 0.2 bindings

use std::env;
use std::io::{self, Read, Write};

// Import WASI 0.2 bindings when targeting wasm32-wasip2
#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
mod wasip2 {
    // Re-export WASI types we need
    pub use wasi::io::streams::{InputStream, OutputStream};
    pub use wasi::sockets::network::{
        ErrorCode, IpAddress, IpAddressFamily, IpSocketAddress, Ipv4Address, Ipv6Address, Network,
    };
    pub use wasi::sockets::tcp::{ShutdownType, TcpSocket};
    pub use wasi::sockets::tcp_create_socket::create_tcp_socket;
    pub use wasi::sockets::udp::UdpSocket;
    pub use wasi::sockets::udp_create_socket::create_udp_socket;
    pub use wasi::sockets::instance_network::instance_network;
    pub use wasi::sockets::ip_name_lookup::{resolve_addresses, ResolveAddressStream};
}

#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
use wasip2::*;

fn main() {
    let args: Vec<String> = env::args().collect();
    let subcommand = args.get(1).map(|s| s.as_str()).unwrap_or("hello");

    let code = match subcommand {
        "hello" => cmd_hello(&args),
        "tcp-client-p2" => {
            let host = args.get(2).map(|s| s.as_str()).unwrap_or("example.com");
            let port = args
                .get(3)
                .and_then(|s| s.parse().ok())
                .unwrap_or(80);
            cmd_tcp_client_p2(host, port)
        }
        "tcp-listen-p2" => {
            let port = args
                .get(2)
                .and_then(|s| s.parse().ok())
                .unwrap_or(8080);
            cmd_tcp_listen_p2(port)
        }
        "udp-echo-p2" => {
            let port = args
                .get(2)
                .and_then(|s| s.parse().ok())
                .unwrap_or(9999);
            cmd_udp_echo_p2(port)
        }
        "dns-resolve-p2" => {
            let name = args.get(2).map(|s| s.as_str()).unwrap_or("example.com");
            cmd_dns_resolve_p2(name)
        }
        "all-p2" => cmd_all_p2(),
        _ => {
            eprintln!("wasm-demo-rust-p2: unknown subcommand '{}'", subcommand);
            eprintln!("Available: hello, tcp-client-p2, tcp-listen-p2, udp-echo-p2, dns-resolve-p2, all-p2");
            1
        }
    };

    std::process::exit(code);
}

fn cmd_hello(args: &[String]) -> i32 {
    println!("hello from wasm-demo-rust-p2 (WASI Preview 2)");
    println!("argv = {:?}", args);
    if let Ok(home) = env::var("HOME") {
        println!("HOME = {}", home);
    }
    if let Ok(pwd) = env::var("PWD") {
        println!("PWD = {}", pwd);
    }
    0
}

#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
fn cmd_tcp_client_p2(host: &str, port: u16) -> i32 {
    println!("tcp-client-p2: connecting to {}:{}", host, port);

    // Get instance network
    let network = instance_network();

    // Create TCP socket
    let socket = match create_tcp_socket(IpAddressFamily::Ipv4) {
        Ok(sock) => sock,
        Err(e) => {
            eprintln!("create-tcp-socket failed: {:?}", e);
            return 1;
        }
    };

    // For demo purposes, use a known IP (example.com = 93.184.216.34)
    let remote_addr = IpSocketAddress {
        address: IpAddress::Ipv4(Ipv4Address([93, 184, 216, 34])),
        port,
    };

    // Start connect
    if let Err(e) = socket.start_connect(&network, remote_addr) {
        eprintln!("start-connect failed: {:?}", e);
        return 1;
    }

    // Subscribe to pollable and wait
    let pollable = socket.subscribe();
    pollable.block();

    // Finish connect
    let (input_stream, output_stream) = match socket.finish_connect() {
        Ok(streams) => streams,
        Err(e) => {
            eprintln!("finish-connect failed: {:?}", e);
            return 1;
        }
    };

    println!("tcp-client-p2: connected!");

    // Send HTTP request
    let request = format!("GET / HTTP/1.0\r\nHost: {}\r\n\r\n", host);
    if let Err(e) = output_stream.blocking_write_and_flush(request.as_bytes()) {
        eprintln!("write failed: {:?}", e);
        return 1;
    }

    println!("tcp-client-p2: sent request");

    // Read response
    let mut buffer = vec![0u8; 4096];
    let mut total_read = 0;

    for _ in 0..10 {
        match input_stream.blocking_read(buffer.len() as u64) {
            Ok(data) => {
                if data.is_empty() {
                    break;
                }
                io::stdout().write_all(&data).unwrap();
                total_read += data.len();

                if total_read > 2048 {
                    println!("\n[truncated]");
                    break;
                }
            }
            Err(e) => {
                eprintln!("read failed: {:?}", e);
                return 1;
            }
        }
    }

    println!("\ntcp-client-p2: read {} bytes total", total_read);
    0
}

#[cfg(not(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2")))]
fn cmd_tcp_client_p2(_host: &str, _port: u16) -> i32 {
    eprintln!("tcp-client-p2: only available on wasm32-wasip2 target");
    1
}

#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
fn cmd_tcp_listen_p2(port: u16) -> i32 {
    println!("tcp-listen-p2: binding to port {}", port);

    let network = instance_network();

    let socket = match create_tcp_socket(IpAddressFamily::Ipv4) {
        Ok(sock) => sock,
        Err(e) => {
            eprintln!("create-tcp-socket failed: {:?}", e);
            return 1;
        }
    };

    // Bind to 0.0.0.0:port
    let local_addr = IpSocketAddress {
        address: IpAddress::Ipv4(Ipv4Address([0, 0, 0, 0])),
        port,
    };

    if let Err(e) = socket.start_bind(&network, local_addr) {
        eprintln!("start-bind failed: {:?}", e);
        return 1;
    }

    let pollable = socket.subscribe();
    pollable.block();

    if let Err(e) = socket.finish_bind() {
        eprintln!("finish-bind failed: {:?}", e);
        return 1;
    }

    // Start listen
    if let Err(e) = socket.start_listen() {
        eprintln!("start-listen failed: {:?}", e);
        return 1;
    }

    pollable.block();

    if let Err(e) = socket.finish_listen() {
        eprintln!("finish-listen failed: {:?}", e);
        return 1;
    }

    println!("tcp-listen-p2: listening, waiting for connection...");

    // Accept one connection
    let (client_socket, input_stream, output_stream) = match socket.accept() {
        Ok(conn) => conn,
        Err(e) => {
            eprintln!("accept failed: {:?}", e);
            return 1;
        }
    };

    println!("tcp-listen-p2: accepted connection");

    // Read some data
    match input_stream.blocking_read(1024) {
        Ok(data) => {
            println!("tcp-listen-p2: received {} bytes", data.len());

            // Echo back
            let reply = format!("pong: received {} bytes\n", data.len());
            if let Err(e) = output_stream.blocking_write_and_flush(reply.as_bytes()) {
                eprintln!("write failed: {:?}", e);
                return 1;
            }

            println!("tcp-listen-p2: sent response, closing");
        }
        Err(e) => {
            eprintln!("read failed: {:?}", e);
            return 1;
        }
    }

    0
}

#[cfg(not(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2")))]
fn cmd_tcp_listen_p2(_port: u16) -> i32 {
    eprintln!("tcp-listen-p2: only available on wasm32-wasip2 target");
    1
}

#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
fn cmd_udp_echo_p2(port: u16) -> i32 {
    println!("udp-echo-p2: binding to port {}", port);

    let network = instance_network();

    let socket = match create_udp_socket(IpAddressFamily::Ipv4) {
        Ok(sock) => sock,
        Err(e) => {
            eprintln!("create-udp-socket failed: {:?}", e);
            return 1;
        }
    };

    let local_addr = IpSocketAddress {
        address: IpAddress::Ipv4(Ipv4Address([0, 0, 0, 0])),
        port,
    };

    if let Err(e) = socket.start_bind(&network, local_addr) {
        eprintln!("start-bind failed: {:?}", e);
        return 1;
    }

    let pollable = socket.subscribe();
    pollable.block();

    if let Err(e) = socket.finish_bind() {
        eprintln!("finish-bind failed: {:?}", e);
        return 1;
    }

    println!("udp-echo-p2: bound, ready to receive");

    // Receive one datagram
    match socket.receive(1) {
        Ok(datagrams) => {
            for datagram in datagrams {
                println!(
                    "udp-echo-p2: received {} bytes from {:?}",
                    datagram.data.len(),
                    datagram.remote_address
                );

                // Echo back
                let outgoing = wasi::sockets::udp::OutgoingDatagram {
                    data: datagram.data.clone(),
                    remote_address: Some(datagram.remote_address),
                };

                if let Err(e) = socket.send(&[outgoing]) {
                    eprintln!("send failed: {:?}", e);
                    return 1;
                }

                println!("udp-echo-p2: echoed back");
            }
        }
        Err(e) => {
            eprintln!("receive failed: {:?}", e);
            return 1;
        }
    }

    0
}

#[cfg(not(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2")))]
fn cmd_udp_echo_p2(_port: u16) -> i32 {
    eprintln!("udp-echo-p2: only available on wasm32-wasip2 target");
    1
}

#[cfg(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2"))]
fn cmd_dns_resolve_p2(name: &str) -> i32 {
    println!("dns-resolve-p2: resolving {}", name);

    let network = instance_network();

    let stream = match resolve_addresses(&network, name) {
        Ok(s) => s,
        Err(e) => {
            eprintln!("resolve-addresses failed: {:?}", e);
            return 1;
        }
    };

    let pollable = stream.subscribe();
    pollable.block();

    // Get resolved addresses
    for i in 0..5 {
        match stream.resolve_next_address() {
            Ok(Some(addr)) => {
                println!("dns-resolve-p2: {} -> {:?}", name, addr);
            }
            Ok(None) => {
                if i == 0 {
                    eprintln!("dns-resolve-p2: no addresses found");
                    return 1;
                }
                break;
            }
            Err(e) => {
                if i == 0 {
                    eprintln!("resolve-next-address failed: {:?}", e);
                    return 1;
                }
                break;
            }
        }
    }

    0
}

#[cfg(not(all(target_arch = "wasm32", target_os = "wasi", target_env = "p2")))]
fn cmd_dns_resolve_p2(_name: &str) -> i32 {
    eprintln!("dns-resolve-p2: only available on wasm32-wasip2 target");
    1
}

fn cmd_all_p2() -> i32 {
    let mut acc = 0;

    println!("=== hello ===");
    acc |= cmd_hello(&vec!["wasm-demo-rust-p2".to_string(), "all-p2".to_string()]);

    println!("\n=== dns-resolve-p2 ===");
    acc |= cmd_dns_resolve_p2("example.com");

    println!("\n=== tcp-client-p2 ===");
    acc |= cmd_tcp_client_p2("example.com", 80);

    if acc == 0 {
        println!("\nall-p2: PASS");
    } else {
        println!("\nall-p2: FAIL (composite={})", acc);
    }

    acc
}
