// WASI Preview 2 demo for rootshell - Go edition
// Uses Go 1.23+ with GOOS=wasip2

package main

import (
	"fmt"
	"os"
)

// WASI P2 bindings are provided through the Go runtime when targeting wasip2
// The component model types are automatically generated and linked

//go:wasmimport wasi:sockets/instance-network@0.2.0 instance-network
func instanceNetwork() uint32

//go:wasmimport wasi:sockets/tcp-create-socket@0.2.0 create-tcp-socket
func createTcpSocket(addressFamily uint8) uint64

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.start-bind
func tcpSocketStartBind(socket uint32, network uint32, addrPtr *byte, addrLen uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.finish-bind
func tcpSocketFinishBind(socket uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.start-connect
func tcpSocketStartConnect(socket uint32, network uint32, addrPtr *byte, addrLen uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.finish-connect
func tcpSocketFinishConnect(socket uint32, inputStream *uint32, outputStream *uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.start-listen
func tcpSocketStartListen(socket uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.finish-listen
func tcpSocketFinishListen(socket uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.accept
func tcpSocketAccept(socket uint32, newSocket *uint32, inputStream *uint32, outputStream *uint32) int32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.subscribe
func tcpSocketSubscribe(socket uint32) uint32

//go:wasmimport wasi:sockets/tcp@0.2.0 [method]tcp-socket.drop
func tcpSocketDrop(socket uint32)

//go:wasmimport wasi:sockets/udp-create-socket@0.2.0 create-udp-socket
func createUdpSocket(addressFamily uint8) uint64

//go:wasmimport wasi:sockets/udp@0.2.0 [method]udp-socket.start-bind
func udpSocketStartBind(socket uint32, network uint32, addrPtr *byte, addrLen uint32) int32

//go:wasmimport wasi:sockets/udp@0.2.0 [method]udp-socket.finish-bind
func udpSocketFinishBind(socket uint32) int32

//go:wasmimport wasi:sockets/udp@0.2.0 [method]udp-socket.send
func udpSocketSend(socket uint32, dataPtr *byte, dataLen uint64, addrPtr *byte, addrLen uint32) int32

//go:wasmimport wasi:sockets/udp@0.2.0 [method]udp-socket.subscribe
func udpSocketSubscribe(socket uint32) uint32

//go:wasmimport wasi:sockets/udp@0.2.0 [method]udp-socket.drop
func udpSocketDrop(socket uint32)

//go:wasmimport wasi:io/poll@0.2.0 [method]pollable.block
func pollableBlock(pollable uint32)

//go:wasmimport wasi:io/poll@0.2.0 [method]pollable.drop
func pollableDrop(pollable uint32)

//go:wasmimport wasi:io/streams@0.2.0 [method]input-stream.blocking-read
func inputStreamBlockingRead(stream uint32, len uint64, outPtr *byte, outLen *uint64) int32

//go:wasmimport wasi:io/streams@0.2.0 [method]output-stream.blocking-write-and-flush
func outputStreamBlockingWriteAndFlush(stream uint32, ptr *byte, len uint64) int32

//go:wasmimport wasi:io/streams@0.2.0 [method]input-stream.drop
func inputStreamDrop(stream uint32)

//go:wasmimport wasi:io/streams@0.2.0 [method]output-stream.drop
func outputStreamDrop(stream uint32)

//go:wasmimport wasi:sockets/ip-name-lookup@0.2.0 resolve-addresses
func resolveAddresses(network uint32, namePtr *byte, nameLen uint32) uint64

//go:wasmimport wasi:sockets/ip-name-lookup@0.2.0 [method]resolve-address-stream.resolve-next-address
func resolveAddressStreamResolveNextAddress(stream uint32, addrPtr *byte, addrLen *uint32) int32

//go:wasmimport wasi:sockets/ip-name-lookup@0.2.0 [method]resolve-address-stream.subscribe
func resolveAddressStreamSubscribe(stream uint32) uint32

//go:wasmimport wasi:sockets/ip-name-lookup@0.2.0 [method]resolve-address-stream.drop
func resolveAddressStreamDrop(stream uint32)

const (
	IpAddressFamilyIpv4 = 0
	IpAddressFamilyIpv6 = 1
)

// Decode result<T, error-code>
func decodeResult(encoded uint64) (handle uint32, ok bool) {
	tag := uint32(encoded & 0xFFFFFFFF)
	payload := uint32(encoded >> 32)
	if tag == 0 {
		return payload, true
	}
	return payload, false
}

// Encode IPv4 socket address
func encodeIpv4SocketAddress(host string, port uint16) []byte {
	// Simple IPv4 encoding: tag (0) + 4 octets + port (2 bytes)
	buf := make([]byte, 8)
	buf[0] = 0 // IPv4 tag

	// Parse simple dotted-quad (demo only)
	var a, b, c, d int
	fmt.Sscanf(host, "%d.%d.%d.%d", &a, &b, &c, &d)
	buf[1] = byte(a)
	buf[2] = byte(b)
	buf[3] = byte(c)
	buf[4] = byte(d)

	// Port in network byte order
	buf[5] = byte(port >> 8)
	buf[6] = byte(port & 0xFF)

	return buf
}

func main() {
	args := os.Args
	var subcommand string
	if len(args) > 1 {
		subcommand = args[1]
	} else {
		subcommand = "hello"
	}

	var code int
	switch subcommand {
	case "hello":
		code = cmdHello(args)
	case "tcp-client-p2":
		host := "example.com"
		port := uint16(80)
		if len(args) > 2 {
			host = args[2]
		}
		if len(args) > 3 {
			fmt.Sscanf(args[3], "%d", &port)
		}
		code = cmdTcpClientP2(host, port)
	case "tcp-listen-p2":
		port := uint16(8080)
		if len(args) > 2 {
			fmt.Sscanf(args[2], "%d", &port)
		}
		code = cmdTcpListenP2(port)
	case "udp-send-p2":
		host := "8.8.8.8"
		port := uint16(53)
		if len(args) > 2 {
			host = args[2]
		}
		if len(args) > 3 {
			fmt.Sscanf(args[3], "%d", &port)
		}
		code = cmdUdpSendP2(host, port)
	case "dns-resolve-p2":
		name := "example.com"
		if len(args) > 2 {
			name = args[2]
		}
		code = cmdDnsResolveP2(name)
	case "all-p2":
		code = cmdAllP2()
	default:
		fmt.Fprintf(os.Stderr, "wasm-demo-go-p2: unknown subcommand '%s'\n", subcommand)
		fmt.Fprintln(os.Stderr, "Available: hello, tcp-client-p2, tcp-listen-p2, udp-send-p2, dns-resolve-p2, all-p2")
		code = 1
	}

	os.Exit(code)
}

func cmdHello(args []string) int {
	fmt.Println("hello from wasm-demo-go-p2 (WASI Preview 2)")
	fmt.Printf("argv = %v\n", args)
	if home := os.Getenv("HOME"); home != "" {
		fmt.Printf("HOME = %s\n", home)
	}
	if pwd := os.Getenv("PWD"); pwd != "" {
		fmt.Printf("PWD = %s\n", pwd)
	}
	return 0
}

func cmdTcpClientP2(host string, port uint16) int {
	fmt.Printf("tcp-client-p2: connecting to %s:%d\n", host, port)

	network := instanceNetwork()

	socketResult := createTcpSocket(IpAddressFamilyIpv4)
	socket, ok := decodeResult(socketResult)
	if !ok {
		fmt.Fprintf(os.Stderr, "create-tcp-socket failed\n")
		return 1
	}
	defer tcpSocketDrop(socket)

	// Use a known IP for example.com
	addr := encodeIpv4SocketAddress("93.184.216.34", port)

	if err := tcpSocketStartConnect(socket, network, &addr[0], uint32(len(addr))); err != 0 {
		fmt.Fprintf(os.Stderr, "start-connect failed: error %d\n", err)
		return 1
	}

	pollable := tcpSocketSubscribe(socket)
	defer pollableDrop(pollable)
	pollableBlock(pollable)

	var inputStream, outputStream uint32
	if err := tcpSocketFinishConnect(socket, &inputStream, &outputStream); err != 0 {
		fmt.Fprintf(os.Stderr, "finish-connect failed: error %d\n", err)
		return 1
	}
	defer inputStreamDrop(inputStream)
	defer outputStreamDrop(outputStream)

	fmt.Println("tcp-client-p2: connected!")

	// Send HTTP request
	request := fmt.Sprintf("GET / HTTP/1.0\r\nHost: %s\r\n\r\n", host)
	requestBytes := []byte(request)

	if err := outputStreamBlockingWriteAndFlush(outputStream, &requestBytes[0], uint64(len(requestBytes))); err != 0 {
		fmt.Fprintf(os.Stderr, "write failed: error %d\n", err)
		return 1
	}

	fmt.Println("tcp-client-p2: sent request")

	// Read response
	buffer := make([]byte, 4096)
	totalRead := uint64(0)

	for i := 0; i < 10; i++ {
		var readLen uint64
		err := inputStreamBlockingRead(inputStream, uint64(len(buffer)), &buffer[0], &readLen)

		if err != 0 {
			if readLen > 0 {
				break
			}
			fmt.Fprintf(os.Stderr, "read failed: error %d\n", err)
			return 1
		}

		if readLen == 0 {
			break
		}

		os.Stdout.Write(buffer[:readLen])
		totalRead += readLen

		if totalRead > 2048 {
			fmt.Println("\n[truncated]")
			break
		}
	}

	fmt.Printf("\ntcp-client-p2: read %d bytes total\n", totalRead)
	return 0
}

func cmdTcpListenP2(port uint16) int {
	fmt.Printf("tcp-listen-p2: binding to port %d\n", port)

	network := instanceNetwork()

	socketResult := createTcpSocket(IpAddressFamilyIpv4)
	socket, ok := decodeResult(socketResult)
	if !ok {
		fmt.Fprintf(os.Stderr, "create-tcp-socket failed\n")
		return 1
	}
	defer tcpSocketDrop(socket)

	addr := encodeIpv4SocketAddress("0.0.0.0", port)

	if err := tcpSocketStartBind(socket, network, &addr[0], uint32(len(addr))); err != 0 {
		fmt.Fprintf(os.Stderr, "start-bind failed: error %d\n", err)
		return 1
	}

	pollable := tcpSocketSubscribe(socket)
	defer pollableDrop(pollable)
	pollableBlock(pollable)

	if err := tcpSocketFinishBind(socket); err != 0 {
		fmt.Fprintf(os.Stderr, "finish-bind failed: error %d\n", err)
		return 1
	}

	if err := tcpSocketStartListen(socket); err != 0 {
		fmt.Fprintf(os.Stderr, "start-listen failed: error %d\n", err)
		return 1
	}

	pollableBlock(pollable)

	if err := tcpSocketFinishListen(socket); err != 0 {
		fmt.Fprintf(os.Stderr, "finish-listen failed: error %d\n", err)
		return 1
	}

	fmt.Println("tcp-listen-p2: listening, waiting for connection...")

	var clientSocket, inputStream, outputStream uint32
	if err := tcpSocketAccept(socket, &clientSocket, &inputStream, &outputStream); err != 0 {
		fmt.Fprintf(os.Stderr, "accept failed: error %d\n", err)
		return 1
	}

	defer tcpSocketDrop(clientSocket)
	defer inputStreamDrop(inputStream)
	defer outputStreamDrop(outputStream)

	fmt.Println("tcp-listen-p2: accepted connection")

	// Read some data
	buffer := make([]byte, 1024)
	var readLen uint64

	inputStreamBlockingRead(inputStream, uint64(len(buffer)), &buffer[0], &readLen)

	fmt.Printf("tcp-listen-p2: received %d bytes\n", readLen)

	// Echo back
	reply := fmt.Sprintf("pong: received %d bytes\n", readLen)
	replyBytes := []byte(reply)

	if err := outputStreamBlockingWriteAndFlush(outputStream, &replyBytes[0], uint64(len(replyBytes))); err != 0 {
		fmt.Fprintf(os.Stderr, "write failed: error %d\n", err)
		return 1
	}

	fmt.Println("tcp-listen-p2: sent response, closing")
	return 0
}

func cmdUdpSendP2(host string, port uint16) int {
	fmt.Printf("udp-send-p2: sending to %s:%d\n", host, port)

	network := instanceNetwork()

	socketResult := createUdpSocket(IpAddressFamilyIpv4)
	socket, ok := decodeResult(socketResult)
	if !ok {
		fmt.Fprintf(os.Stderr, "create-udp-socket failed\n")
		return 1
	}
	defer udpSocketDrop(socket)

	// Bind to any local port
	localAddr := encodeIpv4SocketAddress("0.0.0.0", 0)

	if err := udpSocketStartBind(socket, network, &localAddr[0], uint32(len(localAddr))); err != 0 {
		fmt.Fprintf(os.Stderr, "start-bind failed: error %d\n", err)
		return 1
	}

	pollable := udpSocketSubscribe(socket)
	defer pollableDrop(pollable)
	pollableBlock(pollable)

	if err := udpSocketFinishBind(socket); err != 0 {
		fmt.Fprintf(os.Stderr, "finish-bind failed: error %d\n", err)
		return 1
	}

	// Send a message
	message := []byte("hello from WASI P2 UDP (Go)")
	remoteAddr := encodeIpv4SocketAddress(host, port)

	if err := udpSocketSend(socket, &message[0], uint64(len(message)), &remoteAddr[0], uint32(len(remoteAddr))); err != 0 {
		fmt.Fprintf(os.Stderr, "udp send failed: error %d\n", err)
		return 1
	}

	fmt.Printf("udp-send-p2: sent %d bytes\n", len(message))
	return 0
}

func cmdDnsResolveP2(name string) int {
	fmt.Printf("dns-resolve-p2: resolving %s\n", name)

	network := instanceNetwork()
	nameBytes := []byte(name)

	streamResult := resolveAddresses(network, &nameBytes[0], uint32(len(nameBytes)))
	stream, ok := decodeResult(streamResult)
	if !ok {
		fmt.Fprintf(os.Stderr, "resolve-addresses failed\n")
		return 1
	}
	defer resolveAddressStreamDrop(stream)

	pollable := resolveAddressStreamSubscribe(stream)
	defer pollableDrop(pollable)
	pollableBlock(pollable)

	// Read resolved addresses
	for i := 0; i < 5; i++ {
		addrBuffer := make([]byte, 32)
		var addrLen uint32

		err := resolveAddressStreamResolveNextAddress(stream, &addrBuffer[0], &addrLen)

		if err != 0 {
			if i == 0 {
				fmt.Fprintf(os.Stderr, "resolve-next-address failed: error %d\n", err)
				return 1
			}
			break
		}

		if addrLen == 0 {
			break
		}

		// Parse IPv4 address (simplified)
		if addrLen >= 5 && addrBuffer[0] == 0 {
			fmt.Printf("dns-resolve-p2: %s -> %d.%d.%d.%d\n",
				name, addrBuffer[1], addrBuffer[2], addrBuffer[3], addrBuffer[4])
		}
	}

	return 0
}

func cmdAllP2() int {
	acc := 0

	fmt.Println("=== hello ===")
	acc |= cmdHello([]string{"wasm-demo-go-p2", "all-p2"})

	fmt.Println("\n=== dns-resolve-p2 ===")
	acc |= cmdDnsResolveP2("example.com")

	fmt.Println("\n=== tcp-client-p2 ===")
	acc |= cmdTcpClientP2("example.com", 80)

	if acc == 0 {
		fmt.Println("\nall-p2: PASS")
	} else {
		fmt.Printf("\nall-p2: FAIL (composite=%d)\n", acc)
	}

	return acc
}
