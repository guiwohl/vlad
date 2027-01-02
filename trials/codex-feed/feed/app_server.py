import json
import os
import socket
import base64
import threading
import time

from feed.frames import Opcode, decode, encode


class Timeout(Exception):
    pass


class Refused(Exception):
    pass


class Client:
    def __init__(self, path, name):
        self.socket = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.socket.connect(str(path))
        self.buffer = self._handshake()
        self.messages = []
        self.arrived = threading.Condition()
        self.closed = False
        self.next_id = 0
        threading.Thread(target=self._read, daemon=True).start()
        capabilities = {"experimentalApi": True, "requiredHumanApproval": True}
        self.call("initialize", {"clientInfo": {"name": name, "title": name, "version": "0"}, "capabilities": capabilities})
        self._send({"method": "initialized"})

    def call(self, method, params, timeout=20):
        self.next_id += 1
        wanted = self.next_id
        self._send({"id": wanted, "method": method, "params": params})
        reply = self.wait(lambda m: m.get("id") == wanted and "method" not in m, timeout=timeout, what=method)
        if "error" in reply:
            raise Refused(f"{method}: {reply['error'].get('message')}")
        return reply["result"]

    def answer(self, request, result):
        self._send({"id": request["id"], "result": result})

    def mark(self):
        return len(self.messages)

    def wait(self, matches, since=0, timeout=20, what="message"):
        deadline = time.monotonic() + timeout
        index = since
        with self.arrived:
            while True:
                while index < len(self.messages):
                    if matches(self.messages[index]):
                        return self.messages[index]
                    index += 1
                left = deadline - time.monotonic()
                if left <= 0 or self.closed:
                    raise Timeout(f"no {what} {'after the connection closed' if self.closed else f'in {timeout}s'}")
                self.arrived.wait(left)

    def notified(self, method, since=0, timeout=20, **params):
        def matches(message):
            return message.get("method") == method and all(message["params"].get(k) == v for k, v in params.items())

        return self.wait(matches, since, timeout, method)

    def methods(self, since=0):
        return [m["method"] for m in self.messages[since:] if "method" in m]

    def close(self):
        self.closed = True
        self.socket.close()

    def _handshake(self):
        key = base64.b64encode(os.urandom(16)).decode()
        lines = ["GET / HTTP/1.1", "Host: localhost", "Upgrade: websocket", "Connection: Upgrade", f"Sec-WebSocket-Key: {key}", "Sec-WebSocket-Version: 13"]
        self.socket.sendall(("\r\n".join(lines) + "\r\n\r\n").encode())
        received = b""
        while b"\r\n\r\n" not in received:
            part = self.socket.recv(4096)
            if not part:
                raise Refused("the server closed during the handshake")
            received += part
        head, rest = received.split(b"\r\n\r\n", 1)
        if b" 101 " not in head.split(b"\r\n")[0]:
            raise Refused(head.decode(errors="replace"))
        return rest

    def _send(self, message):
        self.socket.sendall(encode(Opcode.TEXT, json.dumps(message).encode(), os.urandom(4)))

    def _read(self):
        parts = b""
        try:
            while not self.closed:
                frame, self.buffer = decode(self.buffer)
                if frame is None:
                    received = self.socket.recv(65536)
                    if not received:
                        break
                    self.buffer += received
                    continue
                if frame.opcode == Opcode.CLOSE:
                    break
                if frame.opcode == Opcode.PING:
                    self.socket.sendall(encode(Opcode.PONG, frame.payload, os.urandom(4)))
                    continue
                parts += frame.payload
                if frame.final:
                    self._keep(json.loads(parts))
                    parts = b""
        except OSError:
            pass
        with self.arrived:
            self.closed = True
            self.arrived.notify_all()

    def _keep(self, message):
        message["at"] = time.monotonic()
        with self.arrived:
            self.messages.append(message)
            self.arrived.notify_all()
