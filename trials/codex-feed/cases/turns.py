import time

from feed.stage import after, item, method, stage


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("steer a running turn", "Vlad turn/steer", lambda: _steer_vlad(s))
        report.attempt("steer a running turn", "terminal Enter", lambda: _steer_terminal(s))
        report.attempt("stop a running turn", "Vlad turn/interrupt", lambda: _stop_vlad(s))
        report.attempt("stop a running turn", "terminal Esc", lambda: _stop_terminal(s))
    with stage() as s:
        s.joined()
        report.attempt("message queued in the terminal (Tab)", "seen by Vlad", lambda: _queue_terminal(s))
        report.attempt("message queued by Vlad", "Vlad thread/queue/add", lambda: _queue_vlad(s))
        report.attempt("one message queued on each side", "both run", lambda: _queue_both(s))
        s.record("queue")


def _running(s, prompt):
    since = s.vlad.mark()
    s.prompt(prompt)
    turn = s.started(since)
    s.vlad.wait(method("item/agentMessage/delta"), since)
    return since, turn


def _steer_vlad(s):
    since, turn = _running(s, "slow 20 alpha")
    began = time.monotonic()
    s.vlad.call("turn/steer", {"threadId": s.thread, "expectedTurnId": turn, "input": [{"type": "text", "text": "turn left"}]})
    shown = s.terminal.wait_for("› turn left")
    s.completed(since)
    return f"terminal draws it; model received it: {s.model_saw('turn left')}", shown - began


def _steer_terminal(s):
    since, turn = _running(s, "slow 30 beta")
    entered = s.terminal.submit("turn right")
    seen = s.vlad.wait(item("userMessage", "turn right"), since)
    s.completed(since)
    same = seen["params"]["turnId"] == turn
    return f"Vlad gets it in the same turn: {same}", after(entered, seen)


def _stop_vlad(s):
    since, turn = _running(s, "slow 100 gamma")
    began = time.monotonic()
    s.vlad.call("turn/interrupt", {"threadId": s.thread, "turnId": turn})
    shown = s.terminal.wait_for("Conversation interrupted")
    return "terminal says Conversation interrupted", shown - began


def _stop_terminal(s):
    since, turn = _running(s, "slow 100 delta")
    began = time.monotonic()
    s.terminal.press("Escape")
    done = s.completed(since)
    return f"Vlad gets turn/completed {done['params']['turn']['status']}", after(began, done)


def _queue_terminal(s):
    since, turn = _running(s, "slow 50 epsilon")
    s.terminal.type("held by terminal")
    time.sleep(0.5)
    s.terminal.press("Tab")
    s.terminal.wait_for("Queued follow-up inputs")
    held = s.vlad.call("thread/queue/list", {"threadId": s.thread})["data"]
    announced = "thread/queue/changed" in s.vlad.methods(since)
    later = s.vlad.wait(item("userMessage", "held by terminal"), since, 30)
    s.completed(s.vlad.messages.index(later))
    return f"invisible until it runs: server queue has {len(held)} entries, queue/changed sent: {announced}", None


def _add(s, text):
    words = {"threadId": s.thread, "clientUserMessageId": text, "input": [{"type": "text", "text": text}]}
    s.vlad.call("thread/queue/add", words)


def _queue_vlad(s):
    since, turn = _running(s, "slow 40 zeta")
    _add(s, "held by vlad")
    time.sleep(0.3)
    drawn_while_waiting = "held by vlad" in s.terminal.visible()
    first = s.completed(since)
    seen = s.vlad.wait(item("userMessage", "held by vlad"), since)
    shown = s.terminal.wait_for("answer to held by vlad")
    return f"runs after the turn; terminal draws it while waiting: {drawn_while_waiting}; draws it when run: True", shown - first["at"]


def _queue_both(s):
    since, turn = _running(s, "slow 60 eta")
    s.terminal.type("mine from terminal")
    time.sleep(0.5)
    s.terminal.press("Tab")
    s.terminal.wait_for("Queued follow-up inputs")
    _add(s, "mine from vlad")
    s.vlad.wait(item("userMessage", "mine from terminal"), since, 30)
    s.vlad.wait(item("userMessage", "mine from vlad"), since, 30)
    time.sleep(2)
    messages = [m["params"] for m in s.vlad.messages[since:] if item("userMessage")(m)]
    turns = {p["turnId"] for p in messages[1:]}
    answers = [t for t in ("mine from vlad", "mine from terminal") if f"answer to {t}" in s.terminal.screen()]
    return f"both submitted into {len(turns)} turn(s); answered separately: {answers}", None
