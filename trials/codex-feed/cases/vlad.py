import json
import os
import signal
import subprocess
import time
from pathlib import Path

from feed.stage import stage, world
from feed.world import BINARY, CODEX

VLAD = Path(__file__).resolve().parents[3] / "build/vlad"
SOCKET = "app-server-control/app-server-control.sock"
SETTLE = 12
BINARY_NAME = "codex binary, daemon started by a Vlad tab"
EARLIER_NAME = "codex binary, daemon started earlier outside Vlad"
WRAPPER_NAME = "Arch wrapper (adds -c, so no daemon)"
CURE_NAME = "cure: agents.codex_command = codex --no-daemon"


class Vlad:
    def __init__(self, w, program):
        self.world = w
        (w.root / "bin").mkdir()
        (w.root / "bin/codex").symlink_to(program)
        self.instance = f"feedtrial{w.root.name}"
        self.environment = w.environment(PATH=f"{w.root}/bin:/usr/bin:/bin", VLAD_INSTANCE=self.instance, SHELL="/bin/sh")

    def __call__(self, *words):
        done = subprocess.run([VLAD, *words], env=self.environment, cwd=self.world.project, capture_output=True, text=True, timeout=30)
        if done.returncode:
            raise RuntimeError(f"vlad {' '.join(words)}: {done.stderr.strip()}")
        return done.stdout

    def tabs(self):
        return json.loads(self("--json", "tab", "list"))

    def saved(self):
        path = self.world.home / ".local/state/vlad" / self.instance / "organisation.json"
        spaces = json.loads(path.read_text())["entries"]
        return {tab["id"]: tab["conversation"] for entry in spaces for tab in entry.get("space", {}).get("tabs", [])}

    def open(self):
        self("tab", "open", "trial", "--agent", "codex")
        time.sleep(SETTLE)
        return self.tabs()[-1]["tab"]

    def send(self, tab, text):
        self("tab", "send", str(tab), "--no-enter", text)
        time.sleep(1)
        self("tab", "send", str(tab), "")


def run(report):
    if not VLAD.exists():
        report.add("Vlad with two Codex tabs", "build/vlad", "NOT SHOWN: build/vlad is missing")
        return
    for name, program, prepare in ((BINARY_NAME, BINARY, None), (EARLIER_NAME, BINARY, _earlier_daemon), (WRAPPER_NAME, CODEX, None), (CURE_NAME, BINARY, _cure)):
        for hooks in ("with hooks", "without hooks"):
            if name in (EARLIER_NAME, CURE_NAME) and hooks == "without hooks":
                continue
            with world() as w:
                report.attempt(f"Vlad two Codex tabs, {hooks}: run", name, lambda: _trial(report, w, name, program, prepare, hooks))
    report.attempt("hooks of a per-tab app server", "VLAD_TERMINAL they see", _per_tab_hooks)


def _earlier_daemon(vlad):
    started = vlad.world.command("app-server", "daemon", "start")
    if started.returncode:
        raise RuntimeError(started.stderr)


def _cure(vlad):
    vlad("config", "set", "agents.codex_command", '["codex", "--no-daemon"]')


def _connect_hooks(vlad):
    w = vlad.world
    vlad("agent", "hooks", "install", "codex")
    server = w.serve("trust")
    client = w.client(server.socket)
    hooks = client.call("hooks/list", {"cwds": [str(w.project)]})["data"][0]["hooks"]
    state = {hook["key"]: {"trusted_hash": hook["currentHash"]} for hook in hooks}
    edit = {"keyPath": "hooks.state", "value": state, "mergeStrategy": "upsert"}
    client.call("config/batchWrite", {"edits": [edit], "reloadUserConfig": True})
    client.close()
    server.process.kill()
    server.process.wait()


def _conversation_of(w, words):
    for rollout in (w.codex_home / "sessions").rglob("rollout-*.jsonl"):
        if words in rollout.read_text():
            return rollout.stem[-36:]
    return None


def _label(conversation, truth):
    if conversation is None:
        return "nothing"
    return next((f"tab {name}'s" for name, value in truth.items() if value == conversation), "another")


def _daemon_terminal(w):
    for _, words, surroundings in w.processes():
        if b"--managed-daemon" in words:
            found = [v.split(b"=")[1].decode() for v in surroundings if v.startswith(b"VLAD_TERMINAL=")]
            return f"daemon runs with VLAD_TERMINAL={found[0] if found else 'unset'}"
    return "no daemon"


def _holds_a_rollout(pid):
    for handle in Path(f"/proc/{pid}/fd").iterdir():
        try:
            if "rollout-" in os.readlink(handle):
                return True
        except OSError:
            pass
    return False


def _holders(w):
    kinds = set()
    for pid, words, _ in w.processes():
        try:
            if _holds_a_rollout(pid):
                kinds.add("daemon" if b"app-server" in words else "the tab's codex")
        except OSError:
            pass
    return " and ".join(sorted(kinds)) or "nobody"


def _trial(report, w, name, program, prepare, hooks):
    vlad = Vlad(w, program)
    if hooks == "with hooks":
        _connect_hooks(vlad)
    try:
        if prepare:
            prepare(vlad)
        vlad("space", "add", "trial", str(w.project))
        first, second = vlad.open(), vlad.open()
        vlad.send(first, "words of tab one")
        time.sleep(5)
        vlad.send(second, "words of tab two")
        time.sleep(5)
        truth = {"one": _conversation_of(w, "words of tab one"), "two": _conversation_of(w, "words of tab two")}
        if None in truth.values():
            raise RuntimeError(f"a prompt never reached Codex: {truth}")
        saved = vlad.saved()
        right = saved[first] == truth["one"] and saved[second] == truth["two"]
        told = f"tab one saved {_label(saved[first], truth)}, tab two saved {_label(saved[second], truth)}; {'RIGHT' if right else 'WRONG'}"
        report.add(f"Vlad two tabs, {hooks}: conversation saved per tab", name, f"{told}; {_daemon_terminal(w)}; session files held by {_holders(w)}")
        vlad.send(second, "slow 80 busy")
        time.sleep(4)
        status = {tab["tab"]: tab["status"] for tab in vlad.tabs()}
        report.add(f"Vlad two tabs, {hooks}: status while only tab two works", name, f"tab one {status[first]}, tab two {status[second]}")
        if name == WRAPPER_NAME and hooks == "with hooks":
            report.attempt("vlad tab send TEXT in one call", name, lambda: _one_call(w, vlad, first))
        if prepare is _cure:
            report.attempt("both tabs after the core restarts", name, lambda: _returned(vlad, truth))
    finally:
        vlad("core", "stop", "--stop-working-agents")
    return "ran", None


def _one_call(w, vlad, tab):
    vlad("tab", "send", str(tab), "sent in one call")
    time.sleep(8)
    reached = any("sent in one call" in str(request["input"]) for request in w.model.requests)
    return f"reaches the model within 8 s: {reached}", None


def _returned(vlad, truth):
    for pid, words, _ in list(vlad.world.processes()):
        if words[0] == str(VLAD).encode():
            os.kill(pid, signal.SIGKILL)
    for pid, words, _ in list(vlad.world.processes()):
        os.kill(pid, signal.SIGKILL)
    time.sleep(1)
    began = time.monotonic()
    vlad("core", "start")
    wanted = set(truth.values())
    while time.monotonic() - began < SETTLE * 2:
        resumed = {words[words.index(b"resume") + 1].decode() for _, words, _ in vlad.world.processes() if b"resume" in words and b"--no-daemon" in words}
        if resumed == wanted:
            return "after holder and core are killed, both start as codex --no-daemon resume <own id>", time.monotonic() - began
        time.sleep(0.2)
    return f"only {len(resumed & wanted)} of 2 resumed their own conversation", None


def _per_tab_hooks():
    with world() as w:
        log = w.root / "hooks.log"
        hook = {"hooks": [{"type": "command", "command": f"sh -c 'echo $VLAD_TERMINAL >> {log}'"}]}
        (w.codex_home / "hooks.json").write_text(json.dumps({"hooks": {"UserPromptSubmit": [hook]}}))
        trusted = False
        for number in ("7", "8"):
            server = w.serve(f"tab{number}", VLAD_TERMINAL=number)
            client = w.client(server.socket)
            if not trusted:
                listed = client.call("hooks/list", {"cwds": [str(w.project)]})["data"][0]["hooks"]
                state = {h["key"]: {"trusted_hash": h["currentHash"]} for h in listed}
                client.call("config/batchWrite", {"edits": [{"keyPath": "hooks.state", "value": state, "mergeStrategy": "upsert"}], "reloadUserConfig": True})
                trusted = True
            thread = client.call("thread/start", {"cwd": str(w.project)})["thread"]["id"]
            since = client.mark()
            client.call("turn/start", {"threadId": thread, "input": [{"type": "text", "text": f"tab {number}"}]})
            client.notified("turn/completed", since, threadId=thread)
        seen = log.read_text().split()
        return f"server started with 7 and 8, hooks saw {seen}", None
