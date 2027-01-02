import time

from feed.stage import after, method, stage

APPROVAL = "item/commandExecution/requestApproval"
QUESTION = "item/tool/requestUserInput"
ASKING = "Would you like to run"


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("permission answered by Vlad", "Vlad accepts", lambda: _vlad_answers(s, "one", "accept"))
        report.attempt("permission declined by Vlad", "Vlad declines", lambda: _vlad_answers(s, "two", "decline"))
        report.attempt("permission answered in the terminal", "terminal y", lambda: _terminal_answers(s))
        report.attempt("a second answer after the first", "Vlad answers late", lambda: _late_answer(s))
        report.attempt("pending permission and a client joining", "replayed on thread/resume", lambda: _replayed(s))
    with stage() as s:
        s.joined()
        report.attempt("plan mode set by Vlad", "thread/settings/update", lambda: _plan_mode(s))
        report.attempt("question answered by Vlad", "Vlad answers", lambda: _question_vlad(s))
        report.attempt("question answered in the terminal", "terminal Enter", lambda: _question_terminal(s))
        s.record("question")


def _asked(s, prompt, kind=APPROVAL, shown=ASKING):
    since = s.vlad.mark()
    s.prompt(prompt)
    request = s.vlad.wait(method(kind), since)
    s.terminal.wait_for(shown)
    return since, request


def _file(s, label):
    return (s.world.root / f"escalated-{label}").exists()


def _vlad_answers(s, label, decision):
    since, request = _asked(s, f"escalate {label}")
    began = time.monotonic()
    s.vlad.answer(request, {"decision": decision})
    closed = s.terminal.wait_until_gone(ASKING)
    status = s.completed(since)["params"]["turn"]["status"]
    return f"both were asked, terminal dialog closes, command ran: {_file(s, label)}, turn {status}", closed - began


def _terminal_answers(s):
    since, request = _asked(s, "escalate three")
    s.record("approval")
    began = time.monotonic()
    s.terminal.press("y")
    resolved = s.vlad.wait(method("serverRequest/resolved"), since)
    s.completed(since)
    return f"Vlad gets serverRequest/resolved for its request: {resolved['params']['requestId'] == request['id']}, command ran: {_file(s, 'three')}", after(began, resolved)


def _late_answer(s):
    since, request = _asked(s, "escalate four")
    s.terminal.press("y")
    s.completed(since)
    mark = s.vlad.mark()
    s.vlad.answer(request, {"decision": "decline"})
    s.said("still alive")
    errors = [m for m in s.vlad.messages[mark:] if "error" in m]
    return f"ignored without an error to Vlad: {not errors}; first answer stands: {_file(s, 'four')}", None


def _replayed(s):
    since, request = _asked(s, "escalate five")
    late = s.world.client(s.server.socket, "late")
    began = time.monotonic()
    s.join(s.thread, late)
    again = late.wait(method(APPROVAL))
    late.answer(again, {"decision": "accept"})
    closed = s.terminal.wait_until_gone(ASKING)
    s.completed(since)
    return f"same request replayed, the late client can answer it, command ran: {_file(s, 'five')}", after(began, again)


def _settings(s, **values):
    since = s.vlad.mark()
    s.vlad.call("thread/settings/update", {"threadId": s.thread, **values})
    return s.vlad.notified("thread/settings/updated", since, threadId=s.thread)


def _plan_mode(s):
    began = time.monotonic()
    mode = {"mode": "plan", "settings": {"model": "gpt-5.2-codex", "reasoning_effort": None, "developer_instructions": None}}
    _settings(s, collaborationMode=mode)
    shown = s.terminal.wait_for("Plan mode")
    return "terminal footer says Plan mode", shown - began


def _told_model(s, label):
    outputs = [str(i) for r in s.world.model.requests for i in r["input"] if i.get("type") == "function_call_output"]
    return any(label in o and "Yes" in o for o in outputs)


def _question_vlad(s):
    since, request = _asked(s, "ask first", QUESTION, "Proceed with first?")
    began = time.monotonic()
    s.vlad.answer(request, {"answers": {"first": {"answers": ["Yes"]}}})
    closed = s.terminal.wait_until_gone("tab to add notes")
    s.completed(since)
    return f"both were asked, terminal dialog closes, model got the answer: {_told_model(s, 'first')}", closed - began


def _question_terminal(s):
    since, request = _asked(s, "ask second", QUESTION, "Proceed with second?")
    began = time.monotonic()
    s.terminal.press("Enter")
    resolved = s.vlad.wait(method("serverRequest/resolved"), since)
    s.completed(since)
    return f"Vlad gets serverRequest/resolved, model got the answer: {_told_model(s, 'second')}", after(began, resolved)
