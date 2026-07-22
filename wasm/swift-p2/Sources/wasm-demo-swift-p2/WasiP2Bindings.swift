// WASI Preview 2 Component Model bindings for Swift
// These bindings follow the WIT interfaces defined in WASI 0.2 specification

import WASILibc

// MARK: - wasi:io/streams

typealias InputStream = UInt32
typealias OutputStream = UInt32

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]input-stream.read")
func inputStreamRead(_ stream: InputStream, _ len: UInt64, _ outPtr: UnsafeMutablePointer<UInt8>, _ outLen: UnsafeMutablePointer<UInt64>) -> Int32

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]input-stream.blocking-read")
func inputStreamBlockingRead(_ stream: InputStream, _ len: UInt64, _ outPtr: UnsafeMutablePointer<UInt8>, _ outLen: UnsafeMutablePointer<UInt64>) -> Int32

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]output-stream.write")
func outputStreamWrite(_ stream: OutputStream, _ ptr: UnsafePointer<UInt8>, _ len: UInt64) -> Int32

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]output-stream.blocking-write-and-flush")
func outputStreamBlockingWriteAndFlush(_ stream: OutputStream, _ ptr: UnsafePointer<UInt8>, _ len: UInt64) -> Int32

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]input-stream.drop")
func inputStreamDrop(_ stream: InputStream)

@_extern(wasm, module: "wasi:io/streams@0.2.0", name: "[method]output-stream.drop")
func outputStreamDrop(_ stream: OutputStream)

// MARK: - wasi:io/poll

typealias Pollable = UInt32

@_extern(wasm, module: "wasi:io/poll@0.2.0", name: "[method]pollable.ready")
func pollableReady(_ pollable: Pollable) -> Int32

@_extern(wasm, module: "wasi:io/poll@0.2.0", name: "[method]pollable.block")
func pollableBlock(_ pollable: Pollable)

@_extern(wasm, module: "wasi:io/poll@0.2.0", name: "poll")
func poll(_ pollables: UnsafePointer<Pollable>, _ count: UInt32, _ outIndices: UnsafeMutablePointer<UInt32>, _ outCount: UnsafeMutablePointer<UInt32>)

@_extern(wasm, module: "wasi:io/poll@0.2.0", name: "[method]pollable.drop")
func pollableDrop(_ pollable: Pollable)

// MARK: - wasi:sockets/network

typealias Network = UInt32

enum ErrorCode: Int32 {
    case unknown = 0
    case accessDenied = 1
    case notSupported = 2
    case invalidArgument = 3
    case outOfMemory = 4
    case timeout = 5
    case concurrencyConflict = 6
    case notInProgress = 7
    case wouldBlock = 8
    case invalidState = 9
    case newSocketLimit = 10
    case addressNotBindable = 11
    case addressInUse = 12
    case remoteUnreachable = 13
    case connectionRefused = 14
    case connectionReset = 15
    case connectionAborted = 16
    case datagramTooLarge = 17
    case nameUnresolvable = 18
    case temporaryResolverFailure = 19
    case permanentResolverFailure = 20
}

enum IpAddressFamily: UInt8 {
    case ipv4 = 0
    case ipv6 = 1
}

struct Ipv4Address {
    var octets: (UInt8, UInt8, UInt8, UInt8)
}

struct Ipv6Address {
    var segments: (UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16)
}

enum IpAddress {
    case ipv4(Ipv4Address)
    case ipv6(Ipv6Address)
}

struct IpSocketAddress {
    var address: IpAddress
    var port: UInt16
}

@_extern(wasm, module: "wasi:sockets/instance-network@0.2.0", name: "instance-network")
func instanceNetwork() -> Network

// MARK: - wasi:sockets/tcp

typealias TcpSocket = UInt32

enum ShutdownType: UInt8 {
    case receive = 0
    case send = 1
    case both = 2
}

@_extern(wasm, module: "wasi:sockets/tcp-create-socket@0.2.0", name: "create-tcp-socket")
func createTcpSocket(_ addressFamily: UInt8) -> UInt64  // Returns result<tcp-socket, error-code>

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.start-bind")
func tcpSocketStartBind(_ socket: TcpSocket, _ network: Network, _ addrPtr: UnsafePointer<UInt8>, _ addrLen: UInt32) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.finish-bind")
func tcpSocketFinishBind(_ socket: TcpSocket) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.start-connect")
func tcpSocketStartConnect(_ socket: TcpSocket, _ network: Network, _ addrPtr: UnsafePointer<UInt8>, _ addrLen: UInt32) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.finish-connect")
func tcpSocketFinishConnect(_ socket: TcpSocket, _ inputStream: UnsafeMutablePointer<InputStream>, _ outputStream: UnsafeMutablePointer<OutputStream>) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.start-listen")
func tcpSocketStartListen(_ socket: TcpSocket) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.finish-listen")
func tcpSocketFinishListen(_ socket: TcpSocket) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.accept")
func tcpSocketAccept(_ socket: TcpSocket, _ newSocket: UnsafeMutablePointer<TcpSocket>, _ inputStream: UnsafeMutablePointer<InputStream>, _ outputStream: UnsafeMutablePointer<OutputStream>) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.local-address")
func tcpSocketLocalAddress(_ socket: TcpSocket, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.remote-address")
func tcpSocketRemoteAddress(_ socket: TcpSocket, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.is-listening")
func tcpSocketIsListening(_ socket: TcpSocket) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.address-family")
func tcpSocketAddressFamily(_ socket: TcpSocket) -> UInt8

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.shutdown")
func tcpSocketShutdown(_ socket: TcpSocket, _ shutdownType: UInt8) -> Int32

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.subscribe")
func tcpSocketSubscribe(_ socket: TcpSocket) -> Pollable

@_extern(wasm, module: "wasi:sockets/tcp@0.2.0", name: "[method]tcp-socket.drop")
func tcpSocketDrop(_ socket: TcpSocket)

// MARK: - wasi:sockets/udp

typealias UdpSocket = UInt32

struct IncomingDatagram {
    var data: [UInt8]
    var remoteAddress: IpSocketAddress
}

struct OutgoingDatagram {
    var data: [UInt8]
    var remoteAddress: IpSocketAddress?
}

@_extern(wasm, module: "wasi:sockets/udp-create-socket@0.2.0", name: "create-udp-socket")
func createUdpSocket(_ addressFamily: UInt8) -> UInt64  // Returns result<udp-socket, error-code>

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.start-bind")
func udpSocketStartBind(_ socket: UdpSocket, _ network: Network, _ addrPtr: UnsafePointer<UInt8>, _ addrLen: UInt32) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.finish-bind")
func udpSocketFinishBind(_ socket: UdpSocket) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.stream")
func udpSocketStream(_ socket: UdpSocket, _ remoteAddrPtr: UnsafePointer<UInt8>, _ remoteAddrLen: UInt32, _ inputStream: UnsafeMutablePointer<InputStream>, _ outputStream: UnsafeMutablePointer<OutputStream>) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.receive")
func udpSocketReceive(_ socket: UdpSocket, _ maxResults: UInt64, _ dataPtr: UnsafeMutablePointer<UInt8>, _ dataLen: UnsafeMutablePointer<UInt64>, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.send")
func udpSocketSend(_ socket: UdpSocket, _ dataPtr: UnsafePointer<UInt8>, _ dataLen: UInt64, _ addrPtr: UnsafePointer<UInt8>, _ addrLen: UInt32) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.local-address")
func udpSocketLocalAddress(_ socket: UdpSocket, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.remote-address")
func udpSocketRemoteAddress(_ socket: UdpSocket, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.address-family")
func udpSocketAddressFamily(_ socket: UdpSocket) -> UInt8

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.subscribe")
func udpSocketSubscribe(_ socket: UdpSocket) -> Pollable

@_extern(wasm, module: "wasi:sockets/udp@0.2.0", name: "[method]udp-socket.drop")
func udpSocketDrop(_ socket: UdpSocket)

// MARK: - wasi:sockets/ip-name-lookup

typealias ResolveAddressStream = UInt32

@_extern(wasm, module: "wasi:sockets/ip-name-lookup@0.2.0", name: "resolve-addresses")
func resolveAddresses(_ network: Network, _ name: UnsafePointer<UInt8>, _ nameLen: UInt32) -> UInt64  // Returns result<resolve-address-stream, error-code>

@_extern(wasm, module: "wasi:sockets/ip-name-lookup@0.2.0", name: "[method]resolve-address-stream.resolve-next-address")
func resolveAddressStreamResolveNextAddress(_ stream: ResolveAddressStream, _ addrPtr: UnsafeMutablePointer<UInt8>, _ addrLen: UnsafeMutablePointer<UInt32>) -> Int32

@_extern(wasm, module: "wasi:sockets/ip-name-lookup@0.2.0", name: "[method]resolve-address-stream.subscribe")
func resolveAddressStreamSubscribe(_ stream: ResolveAddressStream) -> Pollable

@_extern(wasm, module: "wasi:sockets/ip-name-lookup@0.2.0", name: "[method]resolve-address-stream.drop")
func resolveAddressStreamDrop(_ stream: ResolveAddressStream)

// MARK: - Helper functions

func errorCodeName(_ code: ErrorCode) -> String {
    switch code {
    case .unknown: return "unknown"
    case .accessDenied: return "access-denied"
    case .notSupported: return "not-supported"
    case .invalidArgument: return "invalid-argument"
    case .outOfMemory: return "out-of-memory"
    case .timeout: return "timeout"
    case .concurrencyConflict: return "concurrency-conflict"
    case .notInProgress: return "not-in-progress"
    case .wouldBlock: return "would-block"
    case .invalidState: return "invalid-state"
    case .newSocketLimit: return "new-socket-limit"
    case .addressNotBindable: return "address-not-bindable"
    case .addressInUse: return "address-in-use"
    case .remoteUnreachable: return "remote-unreachable"
    case .connectionRefused: return "connection-refused"
    case .connectionReset: return "connection-reset"
    case .connectionAborted: return "connection-aborted"
    case .datagramTooLarge: return "datagram-too-large"
    case .nameUnresolvable: return "name-unresolvable"
    case .temporaryResolverFailure: return "temporary-resolver-failure"
    case .permanentResolverFailure: return "permanent-resolver-failure"
    }
}

// Decode result<T, error-code> where T is a resource handle (u32)
// WASI Component Model encodes results as: tag (0=ok, 1=err) + payload
func decodeResult(_ encoded: UInt64) -> Result<UInt32, ErrorCode> {
    let tag = UInt32(encoded & 0xFFFFFFFF)
    let payload = UInt32(encoded >> 32)
    
    if tag == 0 {
        return .success(payload)
    } else {
        return .failure(ErrorCode(rawValue: Int32(payload)) ?? .unknown)
    }
}

/// Encode an IPv4 socket address for passing to WASI P2 APIs
func encodeIpv4SocketAddress(_ host: String, port: UInt16) -> [UInt8] {
    var buf = [UInt8](repeating: 0, count: 8)
    // Tag for IPv4 variant (0)
    buf[0] = 0
    // Parse IPv4 address
    let parts = host.split(separator: ".")
    for i in 0..<min(4, parts.count) {
        if let v = UInt8(parts[i]) {
            buf[1 + i] = v
        }
    }
    // Port in network byte order
    buf[5] = UInt8(port >> 8)
    buf[6] = UInt8(port & 0xff)
    return buf
}

/// Helper to run string through a closure with UTF-8 pointer
func withUTF8<R>(_ s: String, _ body: (UnsafePointer<UInt8>, UInt32) -> R) -> R {
    var copy = s
    return copy.withUTF8 { buf in
        let ptr = buf.baseAddress ?? UnsafePointer<UInt8>(bitPattern: 1)!
        return body(ptr, UInt32(buf.count))
    }
}
