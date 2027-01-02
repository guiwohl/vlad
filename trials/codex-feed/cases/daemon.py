import time

from feed.app_server import Refused, Timeout
from feed.stage import TITLE, after, item, method, stage, world
from feed.world import BINARY, CODEX

SOCKET = "app-server-control/app-server-control.sock"
APPROVAL = "item/commandExecution/requestApproval"
WAIT = 30


def run(report):
    for program, name in ((BINARY, "codex binary"), (CODEX, "Arch /usr/bin/codex wrapper (adds -c)")):
        with world() as w:
            report.attempt("does a plain start run the shared daemon", name, lambda: _started(w, program))
    with world() as w:
        report.attempt("does -c tui.terminal_title keep the shared daemon", "codex binary", lambda: _started(w, BINARY, "-c", TITLE))
    with world() as w:
        _shared(report, w)


def _open(w, program, *words):
    terminal = w.terminal(*words, program=program)
    terminal.wait_for("for shortcuts")
    time.sleep(1)
    return terminal


def _daemon_within(w, seconds):
    began = time.monotonic()
    while time.monotonic() - began < seconds:
        if (w.codex_home / SOCKET).exists():
            return time.monotonic() - began
        time.sleep(0.2)
    return None


def _started(w, program, *words):
    _open(w, program, *words)
    took = _daemon_within(w, WAIT)
    return (f"no daemon after {WAIT}s", None) if took is None else ("the daemon starts", took)


def _shared(report, w):
    w.command("app-server", "daemon", "start")
    first = _open(w, BINARY)
    second = _open(w, BINARY)
    vlad = w.client(w.codex_home / SOCKET)
    first.submit("from the first tab")
    first.wait_for("answer to from the first tab")
    second.submit("from the second tab")
    second.wait_for("answer to from the second tab")
    threads = _tab_threads(vlad)
    report.attempt("two tabs on one daemon: threads a second client sees", "thread/loaded/list", lambda: _listed(threads))
    thread = threads["from the first tab"]
    vlad.call("thread/resume", {"threadId": thread, "excludeTurns": True})
    report.attempt("shared daemon: prompt typed in the terminal", "to Vlad userMessage", lambda: _typed(vlad, first, thread))
    report.attempt("shared daemon: prompt sent by Vlad", "to terminal screen", lambda: _sent(vlad, first, thread))
    report.attempt("shared daemon: permission answered by Vlad", "Vlad accepts", lambda: _approved(vlad, first, thread))
    report.attempt("a -c start while a daemon already runs", "Arch wrapper", lambda: _beside(w, vlad))


def _tab_threads(vlad):
    found = {}
    for thread in vlad.call("thread/loaded/list", {})["data"]:
        read = vlad.call("thread/read", {"threadId": thread})["thread"]
        if not read["ephemeral"]:
            found[read["preview"]] = thread
    return found


def _listed(threads):
    return f"one list holds the threads of both tabs ({len(threads)})", None


def _typed(vlad, terminal, thread):
    since = vlad.mark()
    entered = terminal.submit("typed on daemon")
    seen = vlad.wait(item("userMessage", "typed on daemon"), since)
    vlad.notified("turn/completed", since, threadId=thread)
    return "arrives", after(entered, seen)


def _sent(vlad, terminal, thread):
    began = time.monotonic()
    vlad.call("turn/start", {"threadId": thread, "input": [{"type": "text", "text": "sent on daemon"}]})
    shown = terminal.wait_for("answer to sent on daemon")
    return "prompt and answer are drawn", shown - began


def _approved(vlad, terminal, thread):
    since = vlad.mark()
    vlad.call("turn/start", {"threadId": thread, "input": [{"type": "text", "text": "escalate shared"}]})
    request = vlad.wait(method(APPROVAL), since)
    terminal.wait_for("Would you like to run")
    began = time.monotonic()
    vlad.answer(request, {"decision": "accept"})
    closed = terminal.wait_until_gone("Would you like to run")
    vlad.notified("turn/completed", since, threadId=thread)
    return "terminal dialog closes", closed - began


def _beside(w, vlad):
    terminal = _open(w, CODEX)
    terminal.submit("beside the daemon")
    terminal.wait_for("answer to beside the daemon")
    joined = "beside the daemon" in _tab_threads(vlad)
    return f"its thread is loaded in the daemon: {joined}", None
