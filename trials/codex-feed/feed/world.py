import json
import os
import shutil
import signal
import subprocess
import tempfile
import time
from pathlib import Path

from feed.app_server import Client, Refused
from feed.mock_model import MockModel
from feed.terminal import Terminal

CODEX = "/usr/bin/codex"
BINARY = "/usr/lib/openai-codex/bin/codex"
MODEL = "gpt-5.2-codex"


class World:
    def __init__(self, base):
        base.mkdir(parents=True, exist_ok=True)
        self.root = Path(tempfile.mkdtemp(prefix="w", dir=base))
        self.home, self.codex_home, self.run, self.project = (self.root / name for name in ("home", "codex", "run", "project"))
        for folder in (self.home, self.codex_home, self.run, self.project):
            folder.mkdir(mode=0o700)
        subprocess.run(["git", "init", "-q"], cwd=self.project, check=True, env=self.environment())
        self.model = MockModel()
        self.configure("")
        self.clients, self.servers, self.terminals = [], [], 0

    def configure(self, extra):
        (self.codex_home / "config.toml").write_text(f"""
model = "{MODEL}"
model_provider = "mock"
approval_policy = "on-request"
sandbox_mode = "workspace-write"
check_for_update_on_startup = false
{extra}
[model_providers.mock]
name = "mock"
base_url = "{self.model.url}"
experimental_bearer_token = "made-up-token"
wire_api = "responses"
request_max_retries = 0
stream_max_retries = 0

[analytics]
enabled = false

[projects."{self.project}"]
trust_level = "trusted"
""")

    def environment(self, **extra):
        return {
            "PATH": "/usr/bin:/bin",
            "HOME": str(self.home),
            "CODEX_HOME": str(self.codex_home),
            "XDG_RUNTIME_DIR": str(self.run),
            "XDG_CONFIG_HOME": str(self.home / ".config"),
            "XDG_DATA_HOME": str(self.home / ".local/share"),
            "XDG_STATE_HOME": str(self.home / ".local/state"),
            "XDG_CACHE_HOME": str(self.home / ".cache"),
            "TERM": "xterm-256color",
            "LANG": "C.UTF-8",
            **extra,
        }

    def serve(self, name, **extra):
        socket = self.run / f"{name}.sock"
        log = open(self.root / f"{name}.log", "ab")
        process = subprocess.Popen(
            [CODEX, "app-server", "--listen", f"unix://{socket}"], cwd=self.project, env=self.environment(**extra), stdin=subprocess.DEVNULL, stdout=log, stderr=log
        )
        self.servers.append(process)
        _wait_for_socket(socket, process)
        return Server(process, socket)

    def terminal(self, *words, program=CODEX, folder=None, **extra):
        self.terminals += 1
        return Terminal(self.run / "tmux.sock", f"t{self.terminals}", [program, *words], self.environment(**extra), folder or self.project)

    def client(self, socket, name="vlad"):
        client = Client(socket, name)
        self.clients.append(client)
        return client

    def command(self, *words, **extra):
        return subprocess.run([CODEX, *words], cwd=self.project, env=self.environment(**extra), capture_output=True, text=True, timeout=60)

    def processes(self):
        marker = f"CODEX_HOME={self.codex_home}".encode()
        for process in Path("/proc").iterdir():
            if not process.name.isdigit() or int(process.name) == os.getpid():
                continue
            try:
                surroundings = (process / "environ").read_bytes().split(b"\0")
                words = (process / "cmdline").read_bytes().split(b"\0")
            except OSError:
                continue
            if marker in surroundings:
                yield int(process.name), words, surroundings

    def close(self):
        for client in self.clients:
            client.close()
        subprocess.run(["tmux", "-S", str(self.run / "tmux.sock"), "kill-server"], capture_output=True)
        for process in self.servers:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait(timeout=10)
        self._end_the_rest()
        self.model.close()

    def _end_the_rest(self):
        for pid, _, _ in list(self.processes()):
            try:
                os.kill(pid, signal.SIGKILL)
            except ProcessLookupError:
                pass

    def remove(self):
        shutil.rmtree(self.root, ignore_errors=True)


class Server:
    def __init__(self, process, socket):
        self.process, self.socket = process, socket


def _wait_for_socket(socket, process):
    deadline = time.monotonic() + 20
    while not socket.exists():
        if process.poll() is not None or time.monotonic() > deadline:
            raise Refused(f"the app server did not listen on {socket}")
        time.sleep(0.02)
