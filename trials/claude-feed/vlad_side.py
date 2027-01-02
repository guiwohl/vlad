import json
import os
import socketserver
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler
from urllib.parse import parse_qs, urlparse


class VladSide:
    def __init__(self, path):
        self.path = path
        self.events = []
        self.seen = {}
        self.orders = []
        self.handed = 0
        self.living = None
        self.answers = {}
        self.owners = {}
        self.repeated = 0
        self.changed = threading.Condition()
        self.server = None
        self.connections = set()
        self.slowness = 0
        self.open()

    def open(self):
        if os.path.exists(self.path):
            os.unlink(self.path)
        self.server = Server(self.path, handler_for(self))
        os.chmod(self.path, 0o600)
        threading.Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.05}, daemon=True).start()

    def close(self):
        self.server.shutdown()
        self.server.server_close()
        for connection in list(self.connections):
            try:
                connection.shutdown(2)
            except OSError:
                continue
        if os.path.exists(self.path):
            os.unlink(self.path)

    def receive(self, epoch, terminal, lines):
        with self.changed:
            self.owners[epoch] = terminal
            for line in lines:
                event = json.loads(line)
                if event["sequence"] <= self.seen.get(epoch, 0):
                    self.repeated += 1
                    continue
                self.seen[epoch] = event["sequence"]
                if event["kind"] == "hello":
                    self.living = epoch
                if event["kind"] == "request-answered":
                    self.answers.setdefault((epoch, event["request"]), {"decision": None})
                self.events.append({**event, "epoch": epoch, "terminal": terminal, "received": time.time()})
            self.changed.notify_all()

    def order(self, do, **fields):
        with self.changed:
            order = {"id": len(self.orders) + 1, "do": do, **fields}
            self.orders.append(order)
            self.changed.notify_all()
            return order["id"]

    def orders_for(self, epoch):
        return self.orders[self.handed:] if epoch == self.living else []

    def answer(self, request, decision, remark=None):
        with self.changed:
            self.answers[(request["epoch"], request["request"])] = {"decision": decision, "remark": remark}
            self.changed.notify_all()

    def find(self, kind, since=0, **fields):
        return [event for event in self.events[since:] if event["kind"] == kind and all(event.get(k) == v for k, v in fields.items())]

    def wait(self, kind, since=0, timeout=15, where=lambda event: True, **fields):
        end = time.time() + timeout
        with self.changed:
            while True:
                found = [event for event in self.find(kind, since, **fields) if where(event)]
                if found:
                    return found[0]
                left = end - time.time()
                if left <= 0:
                    raise Missing("%s %s in %ss; heard %s" % (kind, fields, timeout, [e["kind"] for e in self.events[since:]][-25:]))
                self.changed.wait(left)

    def carry_out(self, do, timeout=15, **fields):
        number = self.order(do, **fields)
        return self.wait("done", timeout=timeout, order=number)


class Missing(AssertionError):
    pass


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True

    def handle_error(self, request, client_address):
        if not isinstance(sys.exc_info()[1], OSError):
            super().handle_error(request, client_address)


def handler_for(side):
    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def setup(self):
            super().setup()
            side.connections.add(self.connection)

        def finish(self):
            side.connections.discard(self.connection)
            try:
                super().finish()
            except OSError:
                return

        def log_message(self, *_):
            pass

        def query(self):
            return {key: values[0] for key, values in parse_qs(urlparse(self.path).query).items()}

        def do_POST(self):
            body = self.rfile.read(int(self.headers.get("content-length", 0))).decode()
            time.sleep(side.slowness)
            query = self.query()
            side.receive(query["epoch"], query["terminal"], body.split("\n"))
            self.say("{}")

        def do_GET(self):
            query = self.query()
            kind = urlparse(self.path).path.strip("/")
            if kind == "orders":
                self.hold(lambda: side.orders_for(query["epoch"]), side_effect=self.hand_over)
            elif kind == "answer":
                self.hold(lambda: side.answers.get((query["epoch"], int(query["request"]))))

        def hand_over(self, orders):
            side.handed += len(orders)

        def hold(self, look, side_effect=lambda found: None):
            server = side.server
            with side.changed:
                while not look():
                    side.changed.wait(0.5)
                    if side.server is not server:
                        return
                found = look()
                side_effect(found)
            self.say(json.dumps(found))

        def say(self, text):
            data = text.encode()
            try:
                self.send_response(200)
                self.send_header("content-type", "application/json")
                self.send_header("content-length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
            except OSError:
                return

    return Handler
