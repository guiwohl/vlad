import time

from feed.stage import after, method, stage

PLAN_QUESTION = "Implement this plan?"


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("plan mode switched in the terminal", "terminal Shift+Tab", lambda: _plan_terminal(s))
        report.attempt("plan as it is written", "to Vlad item/plan/delta", lambda: _plan_text(s))
        report.attempt("Implement this plan? dialog", "after a plan turn Vlad started", lambda: _plan_dialog(s))
    with stage() as s:
        s.joined()
        report.attempt("model and effort set by Vlad", "thread/settings/update", lambda: _model_vlad(s))
        report.attempt("next typed prompt after that", "model request of the terminal turn", lambda: _model_used(s))
        report.attempt("model picked in the terminal", "terminal /model", lambda: _model_terminal(s))
        report.attempt("effort lowered in the terminal", "terminal Alt+,", lambda: _effort_terminal(s))
        s.record("model")


def _mode(message):
    return message["params"]["threadSettings"]["collaborationMode"]["mode"]


def _plan_terminal(s):
    since = s.vlad.mark()
    began = time.monotonic()
    s.terminal.press("BTab")
    seen = s.vlad.wait(method("thread/settings/updated"), since)
    return f"Vlad gets thread/settings/updated with mode {_mode(seen)}", after(began, seen)


def _plan_text(s):
    since = s.vlad.mark()
    began = time.monotonic()
    s.prompt("plan garden")
    delta = s.vlad.wait(method("item/plan/delta"), since)
    s.completed(since)
    return "arrives as its own item type", after(began, delta)


def _plan_dialog(s):
    time.sleep(1)
    drawn = PLAN_QUESTION in s.terminal.visible()
    if not drawn:
        return "not drawn; it is no server request either", None
    s.record("plan")
    s.said("slow 2 onward")
    time.sleep(1)
    stays = PLAN_QUESTION in s.terminal.visible()
    return f"drawn in the terminal only, no server request; still open after Vlad sends the next turn: {stays}", None


def _settings_after(s, since):
    seen = s.vlad.wait(method("thread/settings/updated"), since)
    settings = seen["params"]["threadSettings"]
    return seen, f"{settings['model']} {settings['effort']}"


def _model_vlad(s):
    began = time.monotonic()
    s.vlad.call("thread/settings/update", {"threadId": s.thread, "model": "gpt-5.5", "effort": "high"})
    shown = s.terminal.wait_for("GPT-5.5 high")
    return "terminal footer follows", shown - began


def _model_used(s):
    since = s.vlad.mark()
    s.terminal.submit("which model")
    s.completed(since)
    request = next(r for r in reversed(s.world.model.requests) if "which model" in str(r["input"][-1]))
    return f"asks for {request['model']} with effort {request['reasoning'].get('effort')}", None


def _model_terminal(s):
    since = s.vlad.mark()
    s.terminal.submit("/model")
    s.terminal.wait_for("Select Model and Effort")
    s.terminal.press("Up", "Enter")
    s.terminal.wait_for("Select Reasoning Level")
    began = time.monotonic()
    s.terminal.press("Enter")
    seen, told = _settings_after(s, since)
    return f"Vlad gets thread/settings/updated: {told}", after(began, seen)


def _effort_terminal(s):
    s.vlad.call("thread/settings/update", {"threadId": s.thread, "effort": "high"})
    s.terminal.wait_for(" high · ")
    since = s.vlad.mark()
    began = time.monotonic()
    s.terminal.press("M-,")
    seen, told = _settings_after(s, since)
    return f"Vlad gets thread/settings/updated: {told}", after(began, seen)
