// WASI Preview 2 demo for rootshell - Swift edition
// Demonstrates WASI P2 socket APIs with TCP client/server examples

import WASILibc

// MARK: - I/O helpers

func eprint(_ s: String) {
    var copy = s
    copy.withUTF8 { buf in
        if let p = buf.baseAddress, buf.count > 0 {
            _ = fwrite(p, 1, buf.count, stderr)
        }
    }
    _ = fputs("\n", stderr)
}

func writeStdout(_ bytes: UnsafePointer<UInt8>, _ count: Int) {
    _ = fwrite(bytes, 1, count, stdout)
}

func getenvString(_ name: String) -> String? {
    guard let p = getenv(name) else { return nil }
    return String(cString: p)
}

// MARK: - Entry point

let args = CommandLine.arguments
let sub = args.count > 1 ? args[1] : "hello"

func parsePort(_ s: String) -> UInt16 {
    return UInt16(s) ?? 0
}

func arg(_ args: [String], _ i: Int, _ def: String) -> String {
    return i < args.count ? args[i] : def
}

let code: Int32
switch sub {
case "hello":
    code = cmdHello(args)
case "tcp-client-p2":
    code = cmdTcpClientP2(arg(args, 2, "example.com"), parsePort(arg(args, 3, "80")))
case "tcp-listen-p2":
    code = cmdTcpListenP2(parsePort(arg(args, 2, "8080")))
case "udp-client-p2":
    code = cmdUdpClientP2(arg(args, 2, "example.com"), parsePort(arg(args, 3, "53")))
case "dns-resolve-p2":
    code = cmdDnsResolveP2(arg(args, 2, "example.com"))
case "all-p2":
    code = cmdAllP2()
default:
    print("wasm-demo-swift-p2: unknown subcommand \(sub)")
    print("Available: hello, tcp-client-p2, tcp-listen-p2, udp-client-p2, dns-resolve-p2, all-p2")
    code = 1
}

exit(code)

// MARK: - Subcommands

func cmdHello(_ args: [String]) -> Int32 {
    print("hello from wasm-demo-swift-p2 (WASI Preview 2)")
    print("argv = \(args)")
    if let h = getenvString("HOME") {
        print("HOME = \(h)")
    }
    if let p = getenvString("PWD") {
        print("PWD = \(p)")
    }
    return 0
}

func cmdTcpClientP2(_ host: String, _ port: UInt16) -> Int32 {
    print("tcp-client-p2: connecting to \(host):\(port)")
    
    // Get the instance network
    let network = instanceNetwork()
    
    // Create TCP socket
    let socketResult = decodeResult(createTcpSocket(IpAddressFamily.ipv4.rawValue))
    guard case .success(let socket) = socketResult else {
        if case .failure(let err) = socketResult {
            eprint("create-tcp-socket failed: \(errorCodeName(err))")
        }
        return 1
    }
    defer { tcpSocketDrop(socket) }
    
    // For simplicity, we'll use a hardcoded IP for the demo
    // In a real implementation, you'd use dns-resolve-p2 first
    let addr = encodeIpv4SocketAddress("93.184.216.34", port: port)  // example.com
    
    // Start connect
    let startErr = addr.withUnsafeBufferPointer { buf in
        tcpSocketStartConnect(socket, network, buf.baseAddress!, UInt32(buf.count))
    }
    
    if startErr != 0 {
        eprint("start-connect failed: error \(startErr)")
        return 1
    }
    
    // Poll until connect is ready
    let pollable = tcpSocketSubscribe(socket)
    defer { pollableDrop(pollable) }
    pollableBlock(pollable)
    
    // Finish connect
    var inputStream: InputStream = 0
    var outputStream: OutputStream = 0
    let finishErr = tcpSocketFinishConnect(socket, &inputStream, &outputStream)
    
    if finishErr != 0 {
        eprint("finish-connect failed: error \(finishErr)")
        return 1
    }
    defer {
        inputStreamDrop(inputStream)
        outputStreamDrop(outputStream)
    }
    
    print("tcp-client-p2: connected!")
    
    // Send HTTP request
    let req = "GET / HTTP/1.0\r\nHost: \(host)\r\n\r\n"
    let writeErr = withUTF8(req) { ptr, len in
        outputStreamBlockingWriteAndFlush(outputStream, ptr, UInt64(len))
    }
    
    if writeErr != 0 {
        eprint("write failed: error \(writeErr)")
        return 1
    }
    
    print("tcp-client-p2: sent request")
    
    // Read response
    var buffer = [UInt8](repeating: 0, count: 4096)
    var totalRead: UInt64 = 0
    var readLen: UInt64 = 0
    
    for _ in 0..<10 {
        let readErr = buffer.withUnsafeMutableBufferPointer { buf in
            inputStreamBlockingRead(inputStream, UInt64(buf.count), buf.baseAddress!, &readLen)
        }
        
        if readErr != 0 {
            if readLen > 0 {
                // Partial read before error
                break
            }
            eprint("read failed: error \(readErr)")
            return 1
        }
        
        if readLen == 0 {
            // EOF
            break
        }
        
        buffer.withUnsafeBufferPointer { buf in
            writeStdout(buf.baseAddress!, Int(readLen))
        }
        totalRead += readLen
        
        if totalRead > 2048 {
            print("\n[truncated]")
            break
        }
    }
    
    print("\ntcp-client-p2: read \(totalRead) bytes total")
    return 0
}

func cmdTcpListenP2(_ port: UInt16) -> Int32 {
    print("tcp-listen-p2: binding to port \(port)")
    
    let network = instanceNetwork()
    
    let socketResult = decodeResult(createTcpSocket(IpAddressFamily.ipv4.rawValue))
    guard case .success(let socket) = socketResult else {
        if case .failure(let err) = socketResult {
            eprint("create-tcp-socket failed: \(errorCodeName(err))")
        }
        return 1
    }
    defer { tcpSocketDrop(socket) }
    
    // Bind to 0.0.0.0:port
    let addr = encodeIpv4SocketAddress("0.0.0.0", port: port)
    let startBindErr = addr.withUnsafeBufferPointer { buf in
        tcpSocketStartBind(socket, network, buf.baseAddress!, UInt32(buf.count))
    }
    
    if startBindErr != 0 {
        eprint("start-bind failed: error \(startBindErr)")
        return 1
    }
    
    let pollable = tcpSocketSubscribe(socket)
    defer { pollableDrop(pollable) }
    pollableBlock(pollable)
    
    let finishBindErr = tcpSocketFinishBind(socket)
    if finishBindErr != 0 {
        eprint("finish-bind failed: error \(finishBindErr)")
        return 1
    }
    
    // Start listen
    let startListenErr = tcpSocketStartListen(socket)
    if startListenErr != 0 {
        eprint("start-listen failed: error \(startListenErr)")
        return 1
    }
    
    pollableBlock(pollable)
    
    let finishListenErr = tcpSocketFinishListen(socket)
    if finishListenErr != 0 {
        eprint("finish-listen failed: error \(finishListenErr)")
        return 1
    }
    
    print("tcp-listen-p2: listening, waiting for connection...")
    
    // Accept one connection
    var clientSocket: TcpSocket = 0
    var clientInputStream: InputStream = 0
    var clientOutputStream: OutputStream = 0
    
    let acceptErr = tcpSocketAccept(socket, &clientSocket, &clientInputStream, &clientOutputStream)
    if acceptErr != 0 {
        eprint("accept failed: error \(acceptErr)")
        return 1
    }
    
    defer {
        tcpSocketDrop(clientSocket)
        inputStreamDrop(clientInputStream)
        outputStreamDrop(clientOutputStream)
    }
    
    print("tcp-listen-p2: accepted connection")
    
    // Read some data
    var buffer = [UInt8](repeating: 0, count: 1024)
    var readLen: UInt64 = 0
    
    _ = buffer.withUnsafeMutableBufferPointer { buf in
        inputStreamBlockingRead(clientInputStream, UInt64(buf.count), buf.baseAddress!, &readLen)
    }
    
    print("tcp-listen-p2: received \(readLen) bytes")
    
    // Echo back
    let reply = "pong: received \(readLen) bytes\n"
    _ = withUTF8(reply) { ptr, len in
        outputStreamBlockingWriteAndFlush(clientOutputStream, ptr, UInt64(len))
    }
    
    print("tcp-listen-p2: sent response, closing")
    return 0
}

func cmdUdpClientP2(_ host: String, _ port: UInt16) -> Int32 {
    print("udp-client-p2: sending to \(host):\(port)")
    
    let network = instanceNetwork()
    
    let socketResult = decodeResult(createUdpSocket(IpAddressFamily.ipv4.rawValue))
    guard case .success(let socket) = socketResult else {
        if case .failure(let err) = socketResult {
            eprint("create-udp-socket failed: \(errorCodeName(err))")
        }
        return 1
    }
    defer { udpSocketDrop(socket) }
    
    // Bind to any local port
    let localAddr = encodeIpv4SocketAddress("0.0.0.0", port: 0)
    let startBindErr = localAddr.withUnsafeBufferPointer { buf in
        udpSocketStartBind(socket, network, buf.baseAddress!, UInt32(buf.count))
    }
    
    if startBindErr != 0 {
        eprint("start-bind failed: error \(startBindErr)")
        return 1
    }
    
    let pollable = udpSocketSubscribe(socket)
    defer { pollableDrop(pollable) }
    pollableBlock(pollable)
    
    let finishBindErr = udpSocketFinishBind(socket)
    if finishBindErr != 0 {
        eprint("finish-bind failed: error \(finishBindErr)")
        return 1
    }
    
    // Send a simple message
    let message = "hello from WASI P2 UDP"
    let remoteAddr = encodeIpv4SocketAddress("8.8.8.8", port: port)
    
    let sendErr = withUTF8(message) { msgPtr, msgLen in
        remoteAddr.withUnsafeBufferPointer { addrBuf in
            udpSocketSend(socket, msgPtr, UInt64(msgLen), addrBuf.baseAddress!, UInt32(addrBuf.count))
        }
    }
    
    if sendErr != 0 {
        eprint("udp send failed: error \(sendErr)")
        return 1
    }
    
    print("udp-client-p2: sent \(message.count) bytes")
    return 0
}

func cmdDnsResolveP2(_ name: String) -> Int32 {
    print("dns-resolve-p2: resolving \(name)")
    
    let network = instanceNetwork()
    
    let streamResult = withUTF8(name) { ptr, len in
        decodeResult(resolveAddresses(network, ptr, len))
    }
    
    guard case .success(let stream) = streamResult else {
        if case .failure(let err) = streamResult {
            eprint("resolve-addresses failed: \(errorCodeName(err))")
        }
        return 1
    }
    defer { resolveAddressStreamDrop(stream) }
    
    // Poll for resolution
    let pollable = resolveAddressStreamSubscribe(stream)
    defer { pollableDrop(pollable) }
    pollableBlock(pollable)
    
    // Read results
    var addrBuffer = [UInt8](repeating: 0, count: 32)
    var addrLen: UInt32 = 0
    
    for i in 0..<5 {
        let resolveErr = addrBuffer.withUnsafeMutableBufferPointer { buf in
            resolveAddressStreamResolveNextAddress(stream, buf.baseAddress!, &addrLen)
        }
        
        if resolveErr != 0 {
            if i == 0 {
                eprint("resolve-next-address failed: error \(resolveErr)")
                return 1
            }
            break
        }
        
        if addrLen == 0 {
            break
        }
        
        // Parse IP address (simplified - assumes IPv4)
        if addrLen >= 5 && addrBuffer[0] == 0 {
            // IPv4 variant
            print("dns-resolve-p2: \(name) -> \(addrBuffer[1]).\(addrBuffer[2]).\(addrBuffer[3]).\(addrBuffer[4])")
        }
    }
    
    return 0
}

func cmdAllP2() -> Int32 {
    var acc: Int32 = 0
    
    print("=== hello ===")
    acc |= cmdHello(["wasm-demo-swift-p2", "all-p2"])
    
    print("\n=== dns-resolve-p2 ===")
    acc |= cmdDnsResolveP2("example.com")
    
    print("\n=== tcp-client-p2 ===")
    acc |= cmdTcpClientP2("example.com", 80)
    
    if acc == 0 {
        print("\nall-p2: PASS")
    } else {
        print("\nall-p2: FAIL (composite=\(acc))")
    }
    
    return acc
}
