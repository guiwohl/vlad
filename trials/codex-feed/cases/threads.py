import json
import time

from feed.app_server import Refused
from feed.stage import RECORDINGS, after, stage

EVENTS = ("SessionStart", "UserPromptSubmit")


def run(report):
    with stage() as s:
        _hook_probe(s)
        s.joined()
        watcher = s.world.client(s.server.socket, "watcher")
        first = s.thread
        report.attempt("which thread: /new", "signs for a client which only watches", lambda: _switch(s, watcher, "/new"))
        report.attempt("which thread: first prompt after /new", "same", lambda: _prompted(s, watcher, "second words"))
        report.attempt("which thread: /resume to a loaded thread", "same", lambda: _resume(s, watcher, first))
        report.attempt("which thread: prompt after that /resume", "same", lambda: _prompted(s, watcher, "third words"))
        report.attempt("which thread: /fork", "same", lambda: _switch(s, watcher, "/fork"))
        report.attempt("which thread: /clear", "same", lambda: _switch(s, watcher, "/clear"))
        s.terminal.submit("fourth words")
        s.terminal.wait_for("answer to fourth words")
        report.attempt("which thread: /side", "same", lambda: _switch(s, watcher, "/side aside words"))
        report.attempt("joining the /side thread", "Vlad thread/resume", lambda: _join_side(s))
        report.attempt("leaving the /side thread", "terminal Ctrl+C", lambda: _leave_side(s, watcher))
        report.attempt("title while the command center is open", "terminal Left", lambda: _center(s))
    with stage() as s:
        s.joined("stored words")
        old = s.thread
        _restart(s)
        report.attempt("which thread: /resume of a thread not loaded", "signs for a client which only watches", lambda: _resume(s, s.vlad, old))
        report.attempt("the title without the -c override", "what the terminal tells", lambda: _untitled(s))


def _hook_probe(s):
    log = s.world.root / "hooks.log"
    command = f"sh -c 'cat >> {log}; echo >> {log}'"
    wanted = {event: [{"hooks": [{"type": "command", "command": command}]}] for event in EVENTS}
    (s.world.codex_home / "hooks.json").write_text(json.dumps({"hooks": wanted}))
    trust(s.vlad, s.world.project)
    s.terminal.end()
    s.terminal = s.open_terminal()


def trust(client, project):
    hooks = client.call("hooks/list", {"cwds": [str(project)]})["data"][0]["hooks"]
    state = {hook["key"]: {"trusted_hash": hook["currentHash"]} for hook in hooks}
    edit = {"keyPath": "hooks.state", "value": state, "mergeStrategy": "upsert"}
    client.call("config/batchWrite", {"edits": [edit], "reloadUserConfig": True})


def _hooks(s):
    log = s.world.root / "hooks.log"
    told = [json.loads(line) for line in log.read_text().splitlines() if line] if log.exists() else []
    return [(h["hook_event_name"], h["session_id"], h.get("source")) for h in told]


def _signs(s, watcher, since, told_before):
    time.sleep(1.5)
    shown = s.shown_thread()
    heard = sorted({m["method"] for m in watcher.messages[since:] if str(m.get("params", {})).find(shown) >= 0})
    hooks = [f"{event}{'/' + source if source else ''}" for event, session, source in _hooks(s)[told_before:] if session == shown]
    return shown, f"notifications naming it: {heard or 'none'}; hooks naming it: {hooks or 'none'}"


def _moved(s, before, began):
    deadline = time.monotonic() + 10
    while time.monotonic() < deadline:
        found = s.named_by(s.terminal.title())
        if len(found) == 1 and found[0] != before:
            return time.monotonic() - began
        time.sleep(0.02)
    raise Refused("the title did not change to another thread")


def _switch(s, watcher, command):
    before, since, told = s.shown_thread(), watcher.mark(), len(_hooks(s))
    entered = s.terminal.submit(command)
    took = _moved(s, before, entered)
    shown, signs = _signs(s, watcher, since, told)
    s.record(f"switch-{command.split()[0].strip('/')}")
    return f"title names the new thread; {signs}", took


def _resume(s, watcher, thread):
    before, since, told = s.shown_thread(), watcher.mark(), len(_hooks(s))
    entered = s.terminal.submit(f"/resume {thread}")
    took = _moved(s, before, entered)
    shown, signs = _signs(s, watcher, since, told)
    return f"title names thread asked for: {shown == thread}; {signs}", took


def _prompted(s, watcher, words):
    since, told = watcher.mark(), len(_hooks(s))
    entered = s.terminal.submit(words)
    s.terminal.wait_for(f"answer to {words}")
    shown, signs = _signs(s, watcher, since, told)
    return signs, None


def _join_side(s):
    s.side = s.shown_thread()
    try:
        s.join(s.side)
    except Refused as error:
        return f"refused: {str(error).split(' for ')[0]}", None
    return "accepted", None


def _leave_side(s, watcher):
    since = watcher.mark()
    began = time.monotonic()
    s.terminal.press("C-c")
    took = _moved(s, s.side, began)
    shown, signs = _signs(s, watcher, since, len(_hooks(s)))
    return f"title goes back; {signs}", took


def _center(s):
    before = s.shown_thread()
    s.terminal.press("Left")
    time.sleep(2)
    still = s.named_by(s.terminal.title()) == [before]
    s.record("command-center")
    s.terminal.press("Escape")
    return f"title still names the thread left behind: {still}", None


def _restart(s):
    s.terminal.end()
    s.vlad.close()
    s.server.process.kill()
    s.server.process.wait()
    s.server.socket.unlink(missing_ok=True)
    s.server = s.world.serve("a")
    s.terminal = s.open_terminal()
    s.vlad = s.world.client(s.server.socket, "watcher")


def _untitled(s):
    s.terminal.end()
    s.terminal = s.open_terminal(titled=False)
    time.sleep(1)
    title = s.terminal.title()
    return f"{title!r} names a loaded thread: {bool(s.named_by(title))}", None
