import json
import os
import socket
import sys
import time
from http.client import HTTPConnection


class OverUnixSocket(HTTPConnection):
    def __init__(self, path):
        super().__init__("vlad", timeout=590)
        self.path = path

    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(self.timeout)
        self.sock.connect(self.path)


def ask(method, path, body=None):
    wire = OverUnixSocket(os.environ["VLAD_FEED_SOCKET"])
    wire.request(method, path, body)
    return wire.getresponse().read().decode()


def main():
    told = json.load(sys.stdin)
    epoch = "hook-%d" % os.getpid()
    owner = "epoch=%s&terminal=%s" % (epoch, os.environ["VLAD_TERMINAL"])
    event = {"sequence": 1, "at": time.time() * 1000, "kind": "settings-hook", "name": told["hook_event_name"], "told": told, "request": 1}
    ask("POST", "/feed?" + owner, json.dumps(event))
    if told["hook_event_name"] != "PermissionRequest":
        return
    decision = json.loads(ask("GET", "/answer?request=1&" + owner))["decision"]
    if decision:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PermissionRequest", "decision": decision}}))


try:
    main()
except OSError:
    sys.exit(0)
