#!/usr/bin/env python3
"""Minimal WebSocket relay for the online duel pair rig.

WHY THIS EXISTS: the shipped relay (relay-server/server.js) needs the `ws` and `pg` packages and a
Postgres database, and none of those are installed here. This stub speaks only what autoload/lan.gd
uses, so two local Godot clients can be paired without the shipped relay and without a database.

PROTOCOL, as read from game/autoload/lan.gd (_on_relay_control and the send block in _poll_ws):
  client -> relay, text:  {"type":"host","game":..,"name":..,"pool":..,"allowWatch":..}
                          {"type":"join","game":..,"name":..,"pool":..,"code":"XXXX"}
                          {"type":"ping"}
  relay -> client, text:  {"type":"hosted","code":"XXXX","pool":..}
                          {"type":"ready","code":"XXXX","pool":..,"opponent":"name","opponentId":""}
                          {"type":"pong"}
                          {"type":"peer_left","reason":"peer_left"}
  after "ready" every binary frame from one side is forwarded verbatim to the other.

Everything is logged to stderr with a room prefix so a failed pairing says where it stopped.
"""
import base64
import hashlib
import json
import os
import socket
import struct
import sys
import threading
import time

GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
PORT = int(os.environ.get("PORT", "8099"))
_log_lock = threading.Lock()


def log(msg):
    with _log_lock:
        sys.stderr.write("STUB %s\n" % msg)
        sys.stderr.flush()


class Conn:
    def __init__(self, sock, addr):
        self.sock = sock
        self.addr = addr
        self.send_lock = threading.Lock()
        self.room = None
        self.name = ""
        self.paired = False
        self.closed = False

    # ---- framing -------------------------------------------------------------------------
    def _recv_exact(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                return None
            buf += chunk
        return buf

    def read_frame(self):
        head = self._recv_exact(2)
        if head is None:
            return None
        b1, b2 = head[0], head[1]
        opcode = b1 & 0x0F
        masked = bool(b2 & 0x80)
        length = b2 & 0x7F
        if length == 126:
            ext = self._recv_exact(2)
            if ext is None:
                return None
            length = struct.unpack(">H", ext)[0]
        elif length == 127:
            ext = self._recv_exact(8)
            if ext is None:
                return None
            length = struct.unpack(">Q", ext)[0]
        mask = None
        if masked:
            mask = self._recv_exact(4)
            if mask is None:
                return None
        payload = self._recv_exact(length) if length else b""
        if payload is None:
            return None
        if mask:
            payload = bytes(payload[i] ^ mask[i % 4] for i in range(len(payload)))
        return opcode, payload

    def send_frame(self, opcode, payload):
        if self.closed:
            return
        header = bytes([0x80 | opcode])
        n = len(payload)
        if n < 126:
            header += bytes([n])
        elif n < 65536:
            header += bytes([126]) + struct.pack(">H", n)
        else:
            header += bytes([127]) + struct.pack(">Q", n)
        with self.send_lock:
            try:
                self.sock.sendall(header + payload)
            except OSError:
                self.closed = True

    def send_json(self, obj):
        self.send_frame(1, json.dumps(obj).encode("utf-8"))

    def close(self):
        self.closed = True
        try:
            self.sock.close()
        except OSError:
            pass


COUNTS = {"host_to_guest": 0, "guest_to_host": 0, "bytes_h2g": 0, "bytes_g2h": 0}
COUNTS_LOCK = threading.Lock()
ROOMS = {}
ROOMS_LOCK = threading.Lock()
_counter = [0]


def new_code():
    _counter[0] += 1
    return "R%03d" % _counter[0]


def handshake(sock):
    data = b""
    while b"\r\n\r\n" not in data:
        chunk = sock.recv(4096)
        if not chunk:
            return False
        data += chunk
        if len(data) > 65536:
            return False
    key = ""
    for line in data.split(b"\r\n"):
        if line.lower().startswith(b"sec-websocket-key:"):
            key = line.split(b":", 1)[1].strip().decode()
    if not key:
        return False
    accept = base64.b64encode(hashlib.sha1((key + GUID).encode()).digest()).decode()
    resp = (
        "HTTP/1.1 101 Switching Protocols\r\n"
        "Upgrade: websocket\r\n"
        "Connection: Upgrade\r\n"
        "Sec-WebSocket-Accept: %s\r\n\r\n" % accept
    )
    sock.sendall(resp.encode())
    return True


def peer_of(conn):
    with ROOMS_LOCK:
        room = ROOMS.get(conn.room)
    if not room:
        return None
    for c in room:
        if c is not conn and not c.closed:
            return c
    return None


def handle_text(conn, text):
    try:
        msg = json.loads(text)
    except ValueError:
        log("bad json from %s: %r" % (conn.addr, text[:120]))
        return
    kind = str(msg.get("type", ""))
    conn.name = str(msg.get("name", ""))
    if kind == "host":
        with ROOMS_LOCK:
            code = new_code()
            conn.room = code
            ROOMS[code] = [conn]
        conn.send_json({"type": "hosted", "code": code, "pool": str(msg.get("pool", "competitive"))})
        log("room %s hosted by %r from %s" % (code, conn.name, conn.addr))
    elif kind == "join":
        code = str(msg.get("code", "")).strip()
        with ROOMS_LOCK:
            room = ROOMS.get(code)
            if room is None:
                err = "no_room"
            elif len(room) >= 2:
                err = "room_full"
            else:
                room.append(conn)
                conn.room = code
                err = ""
        if err:
            conn.send_json({"type": "error", "code": err})
            log("join %s refused: %s" % (code, err))
            return
        with ROOMS_LOCK:
            room = list(ROOMS[code])
        host = room[0]
        pool = str(msg.get("pool", "competitive"))
        for c in room:
            other = host if c is not conn else conn
            c.send_json({
                "type": "ready",
                "code": code,
                "pool": pool,
                "opponent": other.name,
                "opponentId": "",
            })
            c.paired = True
        log("room %s paired: %r + %r" % (code, host.name, conn.name))
    elif kind == "ping":
        conn.send_json({"type": "pong"})
    else:
        log("unhandled text type %r from %s" % (kind, conn.addr))


def serve(sock, addr):
    conn = Conn(sock, addr)
    try:
        if not handshake(sock):
            log("handshake failed from %s" % (addr,))
            conn.close()
            return
        log("connected %s" % (addr,))
        pending = b""
        while not conn.closed:
            frame = conn.read_frame()
            if frame is None:
                break
            opcode, payload = frame
            if opcode == 0x8:
                log("close frame from %r" % (conn.name,))
                break
            if opcode == 0x9:
                conn.send_frame(0xA, payload)
                continue
            if opcode == 0xA:
                continue
            if opcode == 0x0:
                pending += payload
                continue
            if opcode == 0x1:
                data = (pending + payload).decode("utf-8", "replace")
                pending = b""
                handle_text(conn, data)
            elif opcode == 0x2:
                data = pending + payload
                pending = b""
                other = peer_of(conn)
                if other is not None and conn.paired:
                    other.send_frame(0x2, data)
                    with COUNTS_LOCK:
                        if conn.room and ROOMS.get(conn.room) and ROOMS[conn.room][0] is conn:
                            COUNTS["host_to_guest"] += 1
                            COUNTS["bytes_h2g"] += len(data)
                        else:
                            COUNTS["guest_to_host"] += 1
                            COUNTS["bytes_g2h"] += len(data)
                elif conn.room:
                    log("binary %d bytes from %r with no peer yet" % (len(data), conn.name))
    except OSError as exc:
        log("socket error %s: %s" % (addr, exc))
    finally:
        conn.closed = True
        if conn.room:
            other = peer_of(conn)
            if other is not None:
                other.send_json({"type": "peer_left", "reason": "peer_left"})
                log("peer_left sent in room %s to %r" % (conn.room, other.name))
            with ROOMS_LOCK:
                ROOMS.pop(conn.room, None)
        conn.close()
        log("disconnected %r" % (conn.name,))
        log("relayed host->guest %d frames %d bytes, guest->host %d frames %d bytes" % (
            COUNTS["host_to_guest"], COUNTS["bytes_h2g"], COUNTS["guest_to_host"], COUNTS["bytes_g2h"]))


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", PORT))
    srv.listen(8)
    log("listening on 127.0.0.1:%d" % PORT)
    while True:
        sock, addr = srv.accept()
        threading.Thread(target=serve, args=(sock, addr), daemon=True).start()


if __name__ == "__main__":
    main()
