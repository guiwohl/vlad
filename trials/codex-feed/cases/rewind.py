import time

from feed.stage import after, method, stage

GONE = "unwanted words"


def run(report):
    with stage() as s:
        s.joined()
        s.said("kept words")
        turn = s.said(GONE)
        s.terminal.wait_for(f"answer to {GONE}")
        report.attempt("rewind by Vlad", "Vlad thread/revert", lambda: _revert(s, turn))
        report.attempt("terminal screen after that rewind", "what it still shows", lambda: _stale(s))
        report.attempt("model context after that rewind", "next turn", lambda: _context(s))
        report.attempt("terminal Esc Esc on a removed prompt", "terminal backtrack", lambda: _stale_backtrack(s))
        report.attempt("refresh by /resume of the shown thread", "terminal /resume <id>", lambda: _same(s))
        report.attempt("refresh by starting the terminal again", "resume <id>", lambda: _again(s))
    with stage() as s:
        s.joined()
        s.said("kept words")
        s.said(GONE)
        s.terminal.wait_for(f"answer to {GONE}")
        report.attempt("rewind in the terminal", "terminal Esc Esc Enter", lambda: _backtrack(s))


def _revert(s, turn):
    since = s.vlad.mark()
    began = time.monotonic()
    s.vlad.call("thread/revert", {"threadId": s.thread, "beforeTurnId": turn})
    seen = s.vlad.wait(method("thread/reverted"), since)
    return "done, Vlad gets thread/reverted", after(began, seen)


def _stale(s):
    time.sleep(2)
    s.record("rewind-by-vlad")
    kept = GONE in s.terminal.visible()
    return "STALE: still draws the removed turn" if kept else "drops the removed turn", None


def _context(s):
    s.said("after the rewind")
    request = str(s.world.model.requests[-1]["input"])
    return f"removed turn sent: {GONE in request}; kept turn sent: {'kept words' in request}", None


def _stale_backtrack(s):
    s.terminal.press("Escape", "Escape")
    s.terminal.wait_for("Browsing transcript")
    s.terminal.press("Enter")
    time.sleep(2)
    screen = s.terminal.visible()
    s.record("rewind-on-removed")
    failure = next((line.strip(" ■") for line in screen.splitlines() if "Failed to" in line), None)
    return failure or "no error shown", None


def _same(s):
    s.terminal.press("C-c")
    time.sleep(0.5)
    s.terminal.submit(f"/resume {s.thread}")
    time.sleep(2)
    screen = s.terminal.visible()
    already = "Already viewing" in screen
    return f"answers Already viewing: {already}; removed turn still drawn: {GONE in screen}", None


def _again(s):
    s.terminal.end()
    began = time.monotonic()
    s.terminal = s.open_terminal("resume", s.thread)
    s.terminal.wait_for("after the rewind")
    return f"removed turn drawn: {GONE in s.terminal.visible()}", time.monotonic() - began


def _backtrack(s):
    since = s.vlad.mark()
    s.terminal.press("Escape", "Escape")
    s.terminal.wait_for("Browsing transcript")
    began = time.monotonic()
    s.terminal.press("Enter")
    seen = s.vlad.wait(method("thread/reverted"), since)
    return "Vlad gets thread/reverted and must reload the turns", after(began, seen)
