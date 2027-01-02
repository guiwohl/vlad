import shlex
import subprocess
import time

from feed.app_server import Timeout

COLUMNS, LINES = 120, 40


class Terminal:
    def __init__(self, socket, name, command, environment, folder):
        self.tmux = ["tmux", "-S", str(socket), "-f", "/dev/null"]
        self.name = name
        words = ["env", "-i", *(f"{k}={v}" for k, v in environment.items()), *map(str, command)]
        line = shlex.join(words) + "; echo PROGRAM-ENDED $?; sleep 600"
        self._run("new-session", "-d", "-s", name, "-x", str(COLUMNS), "-y", str(LINES), "-c", str(folder), line)

    def screen(self):
        return self._run("capture-pane", "-p", "-t", self.name, "-S", "-200")

    def colored(self):
        return self._run("capture-pane", "-p", "-e", "-t", self.name)

    def type(self, text):
        self._run("send-keys", "-t", self.name, "-l", text)

    def press(self, *keys):
        for key in keys:
            self._run("send-keys", "-t", self.name, key)
            time.sleep(0.15)

    def submit(self, text):
        self.type(text)
        time.sleep(0.4)
        entered = time.monotonic()
        self._run("send-keys", "-t", self.name, "Enter")
        return entered

    def title(self):
        return self._run("display-message", "-p", "-t", self.name, "#{pane_title}").strip()

    def pid(self):
        shell = int(self._run("display-message", "-p", "-t", self.name, "#{pane_pid}"))
        children = _children(shell)
        return children[0] if children else shell

    def visible(self):
        return self._run("capture-pane", "-p", "-t", self.name)

    def wait_for(self, text, timeout=20):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if text in self.screen():
                return time.monotonic()
            time.sleep(0.03)
        raise Timeout(f"terminal {self.name} never showed {text!r}")

    def wait_until_gone(self, text, timeout=20):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if text not in self.visible():
                return time.monotonic()
            time.sleep(0.03)
        raise Timeout(f"terminal {self.name} kept showing {text!r}")

    def end(self):
        self._run("kill-session", "-t", self.name)

    def _run(self, *words):
        return subprocess.run([*self.tmux, *words], capture_output=True, text=True, check=True).stdout


def _children(pid):
    with open(f"/proc/{pid}/task/{pid}/children") as listing:
        return [int(word) for word in listing.read().split()]
