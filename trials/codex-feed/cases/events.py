import time

from feed.stage import after, item, method, stage


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("prompt typed in the terminal", "to Vlad userMessage", lambda: _typed(s))
        report.attempt("answer to a typed prompt", "to Vlad first delta", lambda: _delta(s))
        report.attempt("prompt sent by Vlad", "to terminal screen", lambda: _sent(s))
        report.attempt("the same prompt twice from Vlad", "to terminal screen", lambda: _twice(s))
        report.attempt("join while an answer is streaming", "second client thread/resume", lambda: _midway(s))
        report.attempt("memory of one app server with one thread", "per tab", lambda: _memory(s))
        s.record("events")


def _typed(s):
    since = s.vlad.mark()
    entered = s.terminal.submit("typed words")
    seen = s.vlad.wait(item("userMessage", "typed words"), since)
    s.completed(since)
    return "arrives", after(entered, seen)


def _delta(s):
    since = s.vlad.mark()
    entered = s.terminal.submit("slow 5 drip")
    seen = s.vlad.wait(method("item/agentMessage/delta"), since)
    s.completed(since)
    deltas = s.vlad.methods(since).count("item/agentMessage/delta")
    return f"{deltas} deltas of 5 arrive (mock sends one each 100 ms)", after(entered, seen)


def _sent(s):
    began = time.monotonic()
    s.prompt("sent words")
    shown = s.terminal.wait_for("› sent words")
    s.terminal.wait_for("answer to sent words")
    return "prompt and answer are drawn", shown - began


def _twice(s):
    before = s.terminal.screen().count("› echo me")
    s.said("echo me")
    s.said("echo me")
    time.sleep(1)
    return f"drawn {s.terminal.screen().count('› echo me') - before} times of 2", None


def _midway(s):
    since = s.vlad.mark()
    s.prompt("slow 40 river")
    s.vlad.wait(method("item/agentMessage/delta"), since)
    late = s.world.client(s.server.socket, "late")
    began = time.monotonic()
    s.join(s.thread, late)
    delta = late.wait(method("item/agentMessage/delta"))
    unfinished = [m["params"]["item"]["type"] for m in late.messages if m.get("method") == "item/started"]
    s.completed(since)
    return f"gets unfinished items {unfinished} and the further deltas", after(began, delta)


def _memory(s):
    with open(f"/proc/{s.server.process.pid}/status") as status:
        resident = next(line.split()[1] for line in status if line.startswith("VmRSS"))
    return f"{int(resident) // 1024} MB resident (server only, terminal not counted)", None
