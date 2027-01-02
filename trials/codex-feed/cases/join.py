import time

from feed.app_server import Refused, Timeout
from feed.stage import after, item, stage

ROUTE = "per-tab server"


def run(report):
    with stage() as s:
        thread = s.shown_thread()
        report.attempt("join a new thread before its first message", "Vlad thread/resume", lambda: _refusal(s, thread))
        report.attempt("first message from Vlad without joining", "Vlad turn/start", lambda: _first(s, thread))
        report.attempt("events of that turn without joining", "to Vlad", lambda: _unjoined(s))
        report.attempt("join after the first message", "Vlad thread/resume", lambda: _join(s, thread))
        s.record("join")


def _refusal(s, thread):
    began = time.monotonic()
    try:
        s.join(thread)
    except Refused as error:
        return f"refused: {str(error).split(' for ')[0]}", time.monotonic() - began
    return "accepted", time.monotonic() - began


def _first(s, thread):
    s.thread = thread
    began = time.monotonic()
    s.prompt("first words from vlad")
    shown = s.terminal.wait_for("answer to first words from vlad")
    return "accepted, terminal shows prompt and answer", shown - began


def _unjoined(s):
    time.sleep(0.5)
    seen = sorted({name for name in s.vlad.methods() if name.startswith(("turn/", "item/"))})
    return f"none arrive ({len(seen)} turn/item notifications), only thread status and name" if not seen else f"arrived: {seen}", None


def _join(s, thread):
    began = time.monotonic()
    s.join(thread)
    took = time.monotonic() - began
    since = s.vlad.mark()
    s.terminal.submit("after joining")
    s.vlad.wait(item("userMessage", "after joining"), since)
    return "accepted, later turns arrive", took
