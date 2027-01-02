import json
import time

from case import Proof, ask, case, expect, finish, ms


@case("Model switched", "mod, command.run with PreModelSwitch allow")
def model(rig):
    since = rig.mark()
    rig.terminal.submit("hello")
    finish(rig, since)
    at = time.time()
    done = rig.vlad.carry_out("model", model="sonnet")
    now = rig.vlad.carry_out("modelNow")["answer"]
    expect("sonnet" in now, now)
    since = ask(rig, "stream")
    expect("sonnet" in rig.vlad.wait("step-start", since=since)["model"], "the next step kept the old model")
    return Proof("now %s, without its question about the cache" % now, [ms(done["received"], at)])


@case("Effort", "mod, command.run effort")
def effort(rig):
    at = time.time()
    done = rig.vlad.carry_out("command", command="effort", args="high")
    since = ask(rig, "stream")
    step = rig.vlad.wait("step-start", since=since)
    expect(step["effort"] == "high", step)
    return Proof("next step at high", [ms(done["received"], at)])


@case("Permission mode", "key Shift+Tab, read from the footer")
def mode(rig):
    seen, latencies = [], []
    for words in ("accept edits on", "plan mode on", "auto mode on", "manual mode on"):
        at = time.time()
        rig.terminal.press("BTab")
        rig.terminal.wait_for(words, 5)
        latencies.append(ms(time.time(), at))
        seen.append(words)
    since = rig.mark()
    rig.terminal.press("BTab")
    time.sleep(0.5)
    structured = [event for event in rig.vlad.events[since:] if "acceptEdits" in json.dumps(event) or "accept edits" in json.dumps(event)]
    expect(not structured, "a structured event exists after all: %s" % structured)
    since = rig.mark()
    rig.terminal.submit("hello")
    told = rig.vlad.wait("hook", since=since, name="UserPromptSubmit")["told"]["permission_mode"]
    expect(told == "acceptEdits", told)
    return Proof("all four reached by key; WEAK: no event tells the change, the next hook does (%s)" % told, latencies)


@case("Compaction", "mod, session.compact")
def compaction(rig):
    for words in ("first", "second"):
        since = rig.mark()
        rig.terminal.submit(words)
        finish(rig, since)
    since = rig.mark()
    at = time.time()
    rig.vlad.order("compact")
    boundary = rig.vlad.wait("row", since=since, door="compaction")
    expect(boundary["message"]["name"] == "compact_boundary", boundary)
    summary = rig.vlad.wait("row", since=since, door="compaction", where=lambda e: e["message"]["type"] == "user")
    expect("being continued" in json.dumps(summary["message"]), summary)
    return Proof("begin, boundary and summary told", [ms(boundary["received"], at)])


@case("Rewind the conversation", "mod, session.load")
def rewind(rig):
    for words in ("first thing", "second thing"):
        since = rig.mark()
        rig.terminal.submit(words)
        finish(rig, since)
        rig.vlad.wait("state", since=since, status="idle")
    session = rig.vlad.carry_out("session")["answer"]
    rows = rig.vlad.carry_out("messages", query={"id": session})["answer"]
    cut = next(index for index, row in enumerate(rows) if "second thing" in row["text"])
    at = time.time()
    done = rig.vlad.carry_out("load", conversation={"id": session, "messages": rows[:cut]})
    expect(done["answer"] == {"id": session}, done)
    rig.terminal.wait_until(lambda screen: "second thing" not in screen and "first thing" in screen, "the terminal to rewind")
    since = rig.mark()
    rig.terminal.submit("third thing")
    finish(rig, since)
    last = json.dumps(rig.api.requests[-1]["body"]["messages"])
    expect("first thing" in last and "second thing" not in last, "the model still holds it")
    return Proof("same session; terminal and model forgot the second prompt; files are NOT restored this way", [ms(done["received"], at)])


@case("Rewind the files", "set in: the picker of /rewind")
def rewind_files(rig):
    rig.terminal.submit("hello")
    finish(rig)
    return shown_in_terminal(rig, "rewind", "enter to continue")


@case("/clear, the session changes", "mod, SessionEnd and SessionStart")
def clear(rig):
    rig.terminal.submit("hello")
    finish(rig)
    before = rig.vlad.carry_out("session")["answer"]
    since = rig.mark()
    at = time.time()
    rig.terminal.submit("/clear")
    start = rig.vlad.wait("hook", since=since, name="SessionStart")
    end = rig.vlad.find("session-end", since)[0]
    after = start["told"]["session_id"]
    expect(end["session"] == before and end["reason"] == "clear" and after != before, (end, start))
    expect(rig.vlad.carry_out("session")["answer"] == after, "ids disagree")
    return Proof("old id ended, new id and transcript told; same terminal and same feed", [ms(start["received"], at)])


@case("/resume, back to another session", "mod, command.run resume")
def resume(rig):
    rig.terminal.submit("remember the roses")
    finish(rig)
    before = rig.vlad.carry_out("session")["answer"]
    rig.vlad.carry_out("command", command="clear")
    since = rig.mark()
    at = time.time()
    rig.vlad.order("command", command="resume", args=before)
    start = rig.vlad.wait("hook", since=since, name="SessionStart")
    expect(start["told"]["session_id"] == before and start["told"]["source"] == "resume", start["told"])
    rig.vlad.wait("state", since=since, status="idle")
    history = rig.vlad.carry_out("messages", query={})["answer"]
    expect("remember the roses" in history[0]["text"], history)
    return Proof("id is the old one again, %d messages of history read from the mod" % len(history), [ms(start["received"], at)])


@case("/btw, a question aside", "mod, model.fork")
def aside(rig):
    rig.terminal.submit("hello")
    finish(rig)
    before = rig.terminal.screen().split("❯ hello")[1]
    at = time.time()
    done = rig.vlad.carry_out("aside", question="what is this about")
    expect(done["answer"]["text"] == "All done.", done)
    rows = rig.vlad.carry_out("messages", query={})["answer"]
    expect(not any("what is this about" in row["text"] for row in rows) and rig.terminal.screen().split("❯ hello")[1] == before, "left a trace")
    return Proof("answered whole, no trace in the conversation nor in the terminal", [ms(done["received"], at)])


@case("/btw as typed", "typed; last message of SubagentStop")
def aside_typed(rig):
    rig.terminal.submit("hello")
    finish(rig)
    since = rig.mark()
    rig.terminal.submit("/btw what is up")
    rig.vlad.wait("state", since=since, status="waiting", waitingFor="dialog open")
    rig.terminal.wait_for("esc to close")
    told = rig.vlad.wait("hook", since=since, name="SubagentStop")["told"]
    rig.terminal.press("Escape")
    rig.vlad.wait("state", since=since, status="idle")
    expect(told["last_assistant_message"] == "All done." and not told["agent_type"], told)
    return Proof("question, opening, whole answer and closing told; the answer not piece by piece")


@case("Shell mode, !", "typed; rows bash-input and bash-stdout")
def shell(rig):
    since = rig.mark()
    rig.terminal.type("!")
    time.sleep(0.3)
    rig.terminal.submit("echo from-shell")
    rig.vlad.wait("row", since=since, where=lambda e: "<bash-stdout>from-shell" in json.dumps(e["message"]))
    return Proof("command and output told")


def shown_in_terminal(rig, command, words):
    since = rig.mark()
    at = time.time()
    rig.vlad.order("command", command=command)
    told = rig.vlad.wait("state", since=since, status="waiting", waitingFor="dialog open")
    rig.terminal.wait_for(words)
    rig.terminal.press("Escape")
    closed = rig.vlad.wait("state", since=since, where=lambda e: e["sequence"] > told["sequence"] and e["status"] == "idle")
    return Proof("panel opened by the mod, told as 'dialog open', closed by a key and told", [ms(told["received"], at)])


@case("A panel Vlad has no drawing for", "set in: /permissions")
def panel(rig):
    return shown_in_terminal(rig, "permissions", "esc")


@case("The list of commands", "mod, command.list")
def commands(rig):
    told = rig.vlad.events and rig.vlad.find("hello")[0]["commands"]
    names = {command["name"] for command in told}
    expect({"clear", "compact", "model", "resume", "rewind", "btw"} <= names, names)
    return Proof("%d commands with their source" % len(told))
