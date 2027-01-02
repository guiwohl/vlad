import json
import os
import time

from case import Proof, ask, asked, case, decide, expect, finish, ms, tool_end

COLOUR, FRUIT = "Which colour?", "Which fruit?"


def dialog_closed(rig):
    rig.terminal.wait_until(lambda screen: "esc to cancel" not in screen, "the dialog to close")
    return time.time()


@case("Permission: allow", "mod, PermissionRequest")
def allow(rig):
    since, request = asked(rig, "bash")
    rig.terminal.wait_for("Do you want to proceed?")
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Bash")
    closed = dialog_closed(rig)
    expect(rig.has("made.txt"), "the command did not run")
    return Proof("dialog was up, closed %d ms after the answer" % ms(closed, at), [ms(done["received"], at)])


@case("Permission: how fast a request is told", "mod, PermissionRequest")
def speed_of_request(rig):
    found = []
    for _ in range(5):
        since, request = asked(rig, "bash")
        check = rig.vlad.find("tool-check", since)[0]
        found.append(ms(request["received"], check["at"] / 1000))
        decide(rig, request, "deny", message="No")
        finish(rig, since)
    return Proof("from the decision to ask until Vlad knows", found)


@case("Permission: allow with words", "mod, context of tool.call")
def allow_with_words(rig):
    since, request = asked(rig, "bash")
    decide(rig, request, "allow", remark="Mind the thorns")
    finish(rig, since)
    expect(rig.has("made.txt") and rig.api.heard_by_model("Mind the thorns"), "words lost")
    return Proof("ran, and the model read the words")


@case("Permission: deny with words", "mod, PermissionRequest")
def deny(rig):
    since, request = asked(rig, "bash")
    at = decide(rig, request, "deny", message="Use the shed")
    done = tool_end(rig, since, "Bash")
    finish(rig, since)
    expect(not rig.has("made.txt") and rig.api.heard_by_model("Use the shed"), "not denied")
    return Proof("did not run, the model read the words and went on", [ms(done["received"], at)])


@case("Permission: deny and stop", "mod, PermissionRequest interrupt")
def deny_and_stop(rig):
    since, request = asked(rig, "bash")
    at = decide(rig, request, "deny", message="Stop here", interrupt=True)
    end = finish(rig, since)
    rig.terminal.wait_for("Interrupted")
    steps = rig.vlad.find("step-start", since)
    expect(len(steps) == 1 and not rig.has("made.txt"), "the model was asked again")
    return Proof("turn over, the model not asked again; reason told is %r" % end["reason"], [ms(end["received"], at)])


@case("Permission: always, a rule for the session", "mod, updatedPermissions")
def always(rig):
    since, request = asked(rig, "bash")
    rule = {"type": "addRules", "rules": [{"toolName": "Bash", "ruleContent": "touch *"}], "behavior": "allow", "destination": "session"}
    decide(rig, request, "allow", updatedPermissions=[rule])
    finish(rig, since)
    since = ask(rig, "bash2")
    finish(rig, since)
    expect(rig.has("again.txt") and not rig.vlad.find("request", since), "asked again")
    return Proof("the next touch ran without a question")


@case("Permission: always, as the agent suggests", "mod, permission_suggestions")
def suggested(rig):
    since, request = asked(rig, "bash")
    decide(rig, request, "allow", updatedPermissions=request["suggestions"])
    finish(rig, since)
    rig.terminal.wait_for("accept edits on")
    return Proof("suggestions %s taken as they came" % [one["type"] for one in request["suggestions"]])


@case("Permission answered in the terminal", "keys; mod, tool.run")
def answered_in_terminal(rig):
    since, request = asked(rig, "bash")
    rig.terminal.wait_for("Do you want to proceed?")
    time.sleep(1.5)
    at = time.time()
    rig.terminal.press("1")
    gone = rig.vlad.wait("request-answered", since=since, request=request["request"], by="terminal")
    finish(rig, since)
    expect(rig.has("made.txt"), "did not run")
    decide(rig, request, "deny", message="too late")
    time.sleep(0.5)
    expect(rig.terminal.alive() and not rig.api.heard_by_model("too late"), "a late answer did harm")
    return Proof("told that it is settled; a late answer of Vlad does nothing", [ms(gone["received"], at)])


@case("A long command approved in the terminal", "keys; mod, tool.run")
def settled_before_the_end(rig):
    since, request = asked(rig, "wait")
    rig.terminal.wait_for("Do you want to proceed?")
    time.sleep(1.5)
    at = time.time()
    rig.terminal.press("1")
    settled = rig.vlad.wait("request-answered", since=since, request=request["request"], by="terminal")
    expect(not rig.vlad.find("tool-end", since), "only told at the end of the command")
    tool_end(rig, since, "Bash")
    return Proof("settled when the command starts, not when it ends", [ms(settled["received"], at)])


@case("Two requests in a row", "mod, call id of tool.check")
def two_requests(rig):
    since, first = asked(rig, "two")
    decide(rig, first, "allow")
    second = rig.vlad.wait("request", since=since, where=lambda event: event["request"] != first["request"])
    decide(rig, second, "deny", message="Only one")
    finish(rig, since)
    expect(first["call"] != second["call"] and rig.has("a.txt") and not rig.has("b.txt"), "answers mixed up")
    return Proof("each bound to its own call, first allowed, second denied")


@case("Questions: one choice, several, free text", "mod, updatedInput.answers")
def questions(rig):
    since, request = asked(rig, "ask")
    answers = {COLOUR: "Mauve, please", FRUIT: "Apple, Pear"}
    at = decide(rig, request, "allow", updatedInput={**request["input"], "answers": answers})
    done = tool_end(rig, since, "AskUserQuestion")
    finish(rig, since)
    expect(done["result"]["answers"] == answers and rig.api.heard_by_model("Mauve, please"), done)
    return Proof("free text and two fruits reached the model", [ms(done["received"], at)])


@case("Questions answered in the terminal", "keys; mod hears the answers")
def questions_in_terminal(rig):
    since, request = asked(rig, "ask")
    rig.terminal.wait_for(COLOUR)
    time.sleep(1.5)
    rig.terminal.press("Enter")
    rig.terminal.wait_for("Apple")
    time.sleep(0.5)
    rig.terminal.press("Space")
    time.sleep(0.3)
    rig.terminal.press("Right")
    rig.terminal.wait_for("Submit answers")
    time.sleep(0.5)
    rig.terminal.press("Enter")
    done = tool_end(rig, since, "AskUserQuestion")
    rig.vlad.wait("request-answered", since=since, request=request["request"], by="terminal")
    expect(done["result"]["answers"] == {COLOUR: "Red", FRUIT: "Apple"}, done["result"])
    return Proof("answers %s told" % json.dumps(done["result"]["answers"]))


def plan_approved(mode, footer):
    def prove(rig):
        since, request = asked(rig, "plan")
        expect(request["input"]["plan"].startswith("# Plan") and os.path.exists(request["input"]["planFilePath"]), request["input"])
        at = decide(rig, request, "allow", updatedPermissions=[{"type": "setMode", "mode": mode, "destination": "session"}])
        done = tool_end(rig, since, "ExitPlanMode")
        finish(rig, since)
        rig.terminal.wait_for(footer)
        stop = rig.vlad.wait("hook", since=since, name="Stop")
        expect(stop["told"]["permission_mode"] == mode, stop["told"]["permission_mode"])
        return Proof("plan text and path told; mode is now %s" % mode, [ms(done["received"], at)])
    return prove


PLANNING = ["--permission-mode", "plan"]
case("Plan approved, ask for each edit", "mod, setMode default", flags=PLANNING)(plan_approved("default", "manual mode on"))
case("Plan approved, accept edits", "mod, setMode acceptEdits", flags=PLANNING)(plan_approved("acceptEdits", "accept edits on"))
case("Plan approved, auto mode", "mod, setMode auto", flags=PLANNING)(plan_approved("auto", "auto mode on"))


@case("Plan sent back with words", "mod, PermissionRequest deny", flags=PLANNING)
def plan_sent_back(rig):
    since, request = asked(rig, "plan")
    decide(rig, request, "deny", message="Dig deeper")
    finish(rig, since)
    rig.terminal.wait_for("plan mode on")
    expect(rig.api.heard_by_model("Dig deeper"), "words lost")
    return Proof("still planning, the model read the words")


@case("Plan approved without updatedInput", "mod, a bare allow", flags=PLANNING)
def plan_bare_allow(rig):
    since, request = asked(rig, "plan-now")
    rig.vlad.answer(request, {"behavior": "allow"})
    rig.vlad.wait("request-answered", since=since)
    time.sleep(2)
    expect("Exit plan mode?" in rig.terminal.screen(), "the dialog closed")
    return Proof("TRAP: ignored in silence, the dialog stays; updatedInput is required")
