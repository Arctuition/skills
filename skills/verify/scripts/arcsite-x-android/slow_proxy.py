"""HTTP CONNECT proxy that delays client->server data for ArcSite API hosts.

Usage: slow_proxy.py [port] [delay-file]

The delay in seconds is re-read from the delay file for every chunk, so it can be
changed while the app is running. Each connection's first chunk (the TLS
ClientHello) passes undelayed, so the client's 5 s connect timeout is not hit.
The emulator hands over IPs, not names, so hosts are matched by resolving
ARCX_SLOW_HOSTS (comma separated) on each tunnel. Each tunnel logs when it opens.
"""

import asyncio
import os
import pathlib
import socket
import sys
import time

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8899
DELAY_FILE = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path(__file__).with_name("proxy_delay.txt")


def current_delay() -> float:
    try:
        return float(DELAY_FILE.read_text().strip() or 0)
    except (OSError, ValueError):
        return 0.0


DELAYED_HOSTS = tuple(os.environ.get("ARCX_SLOW_HOSTS", "testapi.arcsite.com,api.arcsite.com").split(","))


def delayed_ips() -> set[str]:
    ips = set()
    for h in DELAYED_HOSTS:
        try:
            ips |= {ai[4][0] for ai in socket.getaddrinfo(h, 443, proto=socket.IPPROTO_TCP)}
        except OSError:
            pass
    return ips


def log(msg: str) -> None:
    print(f"{time.strftime('%H:%M:%S')} {msg}", flush=True)


async def pipe(reader, writer, delayed: bool) -> None:
    try:
        first = True
        while data := await reader.read(65536):
            # Let the ClientHello through so the connection is set up within
            # the client's connect timeout; delay what follows.
            if delayed and not first and (d := current_delay()) > 0:
                await asyncio.sleep(d)
            first = False
            writer.write(data)
            await writer.drain()
    except (ConnectionError, asyncio.IncompleteReadError):
        pass
    finally:
        writer.close()


async def handle(client_reader, client_writer) -> None:
    try:
        head = await client_reader.readuntil(b"\r\n\r\n")
    except (asyncio.IncompleteReadError, asyncio.LimitOverrunError):
        client_writer.close()
        return
    first = head.split(b"\r\n", 1)[0].decode(errors="replace")
    parts = first.split()
    if len(parts) < 2 or parts[0] != "CONNECT":
        client_writer.write(b"HTTP/1.1 405 Method Not Allowed\r\n\r\n")
        client_writer.close()
        return
    host, _, port = parts[1].rpartition(":")
    delayed = "arcsite" in host or host in delayed_ips()
    try:
        up_reader, up_writer = await asyncio.open_connection(host, int(port))
    except OSError as e:
        log(f"connect failed {host}:{port} {e}")
        client_writer.write(b"HTTP/1.1 502 Bad Gateway\r\n\r\n")
        client_writer.close()
        return
    log(f"tunnel {host}:{port} delayed={delayed} delay={current_delay()}s")
    client_writer.write(b"HTTP/1.1 200 Connection Established\r\n\r\n")
    await client_writer.drain()
    await asyncio.gather(
        pipe(client_reader, up_writer, delayed),
        pipe(up_reader, client_writer, False),
    )


async def main() -> None:
    server = await asyncio.start_server(handle, "127.0.0.1", PORT)
    log(f"listening on 127.0.0.1:{PORT}, delay file {DELAY_FILE}")
    async with server:
        await server.serve_forever()


asyncio.run(main())
