import signal
import time

from feed.stage import after, method, stage


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("terminal quit during a turn", "terminal /quit", lambda: _quit(s))
        report.attempt("terminal killed during a turn", "SIGHUP by closing its pane", lambda: _hangup(s))
        report.attempt("app server killed during a turn", "what both sides see", lambda: _death(s))
        report.attempt("terminal after a new server on the same socket", "reconnects", lambda: _reconnect(s))
        report.attempt("thread after the server died", "Vlad thread/resume", lambda: _after_death(s))
        s.record("after-death")


def _streaming(s, prompt):
    since = s.vlad.mark()
    s.prompt(prompt)
    s.vlad.wait(method("item/agentMessage/delta"), since)
    return since


def _finished(s, since, label):
    done = s.completed(since)
    status = done["params"]["turn"]["status"]
    answers = [m["params"]["item"]["text"] for m in s.vlad.messages[since:] if m.get("method") == "item/completed" and m["params"]["item"]["type"] == "agentMessage"]
    return f"turn goes on and is {status}, all pieces there: {f'{label}-29' in answers[-1]}"


def _quit(s):
    since = _streaming(s, "slow 30 otter")
    s.terminal.submit("/quit")
    s.terminal.wait_for("PROGRAM-ENDED")
    s.record("quit")
    told = "Any running work continues" in s.terminal.screen()
    result = _finished(s, since, "otter")
    return f"{result}; terminal says work continues: {told}", None


def _hangup(s):
    s.terminal = s.open_terminal("resume", s.thread)
    since = _streaming(s, "slow 30 heron")
    s.terminal.end()
    return _finished(s, since, "heron"), None


def _death(s):
    s.terminal = s.open_terminal("resume", s.thread)
    _streaming(s, "slow 100 crane")
    began = time.monotonic()
    s.server.process.send_signal(signal.SIGKILL)
    s.server.process.wait()
    shown = s.terminal.wait_for("Reconnecting to server")
    s.record("server-dead")
    return f"terminal shows Reconnecting and stays up; Vlad socket closed: {s.vlad.closed}", shown - began


def _reconnect(s):
    s.server.socket.unlink(missing_ok=True)
    began = time.monotonic()
    s.server = s.world.serve("a")
    back = s.terminal.wait_for("for shortcuts")
    interrupted = "Conversation interrupted" in s.terminal.visible()
    s.terminal.submit("back again")
    s.terminal.wait_for("answer to back again")
    return f"by itself, marks the cut turn interrupted: {interrupted}, next prompt works", back - began


def _after_death(s):
    s.vlad = s.world.client(s.server.socket, "again")
    began = time.monotonic()
    turns = s.vlad.call("thread/resume", {"threadId": s.thread})["thread"]["turns"]
    cut = [t for t in turns if t["status"] == "interrupted"]
    kinds = [i["type"] for i in cut[-1]["items"]] if cut else []
    return f"resumes; the cut turn is interrupted and keeps only {kinds}", time.monotonic() - began
