"""Komentoriviasiakas TrueRAT-kuuntelijalle (sama pituusprefiksikehys)."""

import argparse
import os
import socket
import struct
import sys

FRAME_HEADER = struct.Struct("!I")


def recv_exact(sock: socket.socket, size: int) -> bytes:
    buf = bytearray()
    while len(buf) < size:
        chunk = sock.recv(size - len(buf))
        if not chunk:
            raise ConnectionError("yhteys katkesi kesken kehyksen")
        buf.extend(chunk)
    return bytes(buf)


def recv_frame(sock: socket.socket) -> bytes:
    (size,) = FRAME_HEADER.unpack(recv_exact(sock, FRAME_HEADER.size))
    return recv_exact(sock, size)


def send_frame(sock: socket.socket, payload: bytes) -> None:
    sock.sendall(FRAME_HEADER.pack(len(payload)) + payload)


def main() -> int:
    parser = argparse.ArgumentParser(description="TrueRAT-asiakas")
    parser.add_argument("host")
    parser.add_argument("--port", type=int, default=9090)
    parser.add_argument("--token", default="", help="oletus: $RAT_TOKEN")
    parser.add_argument("-c", "--command", help="suorita yksi komento ja poistu")
    args = parser.parse_args()

    token = args.token or os.environ.get("RAT_TOKEN", "")
    if not token:
        parser.error("token puuttuu (--token tai RAT_TOKEN)")

    with socket.create_connection((args.host, args.port), timeout=10) as sock:
        send_frame(sock, token.encode())
        if recv_frame(sock).strip() != b"ok":
            print("tunnistautuminen epäonnistui", file=sys.stderr)
            return 1

        if args.command is not None:
            send_frame(sock, args.command.encode())
            sys.stdout.write(recv_frame(sock).decode("utf-8", "replace"))
            return 0

        for line in sys.stdin:
            command = line.rstrip("\n")
            if not command:
                continue
            send_frame(sock, command.encode())
            if command.strip() in {"exit", "quit"}:
                break
            sys.stdout.write(recv_frame(sock).decode("utf-8", "replace"))
            sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
