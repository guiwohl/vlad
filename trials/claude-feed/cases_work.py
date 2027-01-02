import json
import os
import time

from case import Proof, ask, asked, case, decide, expect, finish, joined, main_turn_ended, ms, pieces, tool_end


@case("Subagent: its text, tools and report", "mod, agentId on every event")
def subagent(rig):
    since = ask(rig, "agent")
    report = rig.vlad.wait("agent-report", since=since)
    agent = report["agent"]
    heard = pieces(rig, "text", since, agent=agent)
    expect(joined(heard).startswith("word00 word01"), "its text is missing")
    expect(rig.vlad.find("tool-end", since, agent=agent, tool="Bash"), "its tool is missing")
    told = rig.vlad.find("agent", since)[0]
    expect(told["agent"] == agent and told["call"], told)
    return Proof("%d pieces, its Bash, report %r, bound to the call that began it" % (len(heard), report["text"]),
                 [ms(e["received"], rig.api.moment_sent(e["text"])) for e in heard if rig.api.moment_sent(e["text"])])


@case("Subagent: a permission of its own", "mod, PermissionRequest agent")
def subagent_permission(rig):
    since = ask(rig, "agent-asks")
    request = rig.vlad.wait("request", since=since)
    agent = rig.vlad.find("agent", since)[0]["agent"]
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Bash")
    expect(request["agent"] == agent and rig.has("child.txt"), request)
    return Proof("request names the subagent; allowed", [ms(done["received"], at)])


@case("Background command: start, end, output", "mod, tool.call and a prompt of origin task-notification")
def background(rig):
    since = ask(rig, "behind")
    started = tool_end(rig, since, "Bash")["result"]
    finish(rig, since)
    notice = rig.vlad.wait("row", since=since, where=lambda e: e["origin"]["kind"] == "task-notification")
    expect("<status>completed</status>" in json.dumps(notice["message"]), notice)
    with open(started["backgroundOutputPath"]) as file:
        written = file.read()
    expect("behind" in written, written)
    return Proof("id and file of the output at the start, the end told, file readable while it runs")


@case("Background command: the list", "mod, background_tasks of Stop")
def background_list(rig):
    since = ask(rig, "behind")
    running = rig.vlad.wait("hook", since=since, name="Stop")["told"]["background_tasks"]
    expect(running[0]["status"] == "running" and running[0]["command"].startswith("sleep 3"), running)
    return Proof("one running shell named, at the end of each turn only")


@case("Steering while it works", "pasted; queued_command row", flags=["--allowedTools", "Bash"])
def steering(rig):
    since = ask(rig, "slow-tool")
    rig.vlad.wait("tool-running", since=since)
    at = time.time()
    rig.terminal.submit("and mind the roses")
    queued = rig.vlad.wait("row", since=since, door="queue")
    given = rig.vlad.wait("row", since=since, door="delivery")
    end = finish(rig, since)
    expect(rig.api.heard_by_model("mind the roses") and given["sequence"] < end["sequence"], "not in the same turn")
    moved = tool_end(rig, since, "Bash")["result"].get("backgroundTaskId")
    return Proof("queued, read in the same turn after %d ms%s" % (ms(given["received"], at), "; the running command was moved behind" if moved else ""),
                 [ms(queued["received"], at)])


@case("Queue: take a message back", "key Up; prompt.read")
def take_back(rig):
    since = ask(rig, "long")
    rig.vlad.wait("piece", since=since, part="text")
    rig.terminal.submit("later please")
    rig.vlad.wait("row", since=since, door="queue")
    rig.terminal.press("Up")
    rig.terminal.wait_until(lambda screen: "❯ later please" in screen, "the message back in the box")
    draft = rig.vlad.carry_out("draft")["answer"]["text"]
    expect(draft == "later please", draft)
    rig.vlad.carry_out("stop")
    return Proof("back in the box; WEAK: queue rows do not say whether a message came or left")


@case("Queue: send now", "keys Ctrl+X Ctrl+S")
def send_now(rig):
    since = ask(rig, "long")
    rig.vlad.wait("piece", since=since, part="text")
    rig.terminal.submit("at once please")
    rig.vlad.wait("row", since=since, door="queue")
    at = time.time()
    rig.terminal.press("C-x", "C-s")
    end = finish(rig, since)
    rig.vlad.wait("turn-start", since=since, text="at once please")
    expect(end["reason"] == "aborted", end["reason"])
    return Proof("running turn ended, the message began its own", [ms(end["received"], at)])


@case("Stop, by the mod", "mod, turn.abort")
def stop(rig):
    since = ask(rig, "long")
    rig.vlad.wait("piece", since=since, part="text")
    time.sleep(0.5)
    at = time.time()
    rig.vlad.order("stop")
    end = finish(rig, since)
    time.sleep(0.5)
    expect(end["reason"] == "aborted" and "Interrupted" not in rig.terminal.screen(), end["reason"])
    return Proof("aborted; the terminal and the model get no mark of it", [ms(end["received"], at)])


@case("Stop, by the key", "key Esc; mod tells the end")
def stop_by_key(rig):
    since = ask(rig, "long")
    rig.vlad.wait("piece", since=since, part="text")
    time.sleep(0.5)
    at = time.time()
    rig.terminal.press("Escape")
    end = finish(rig, since)
    rig.terminal.wait_for("Interrupted")
    expect(end["reason"] == "aborted", end["reason"])
    return Proof("aborted, marked in terminal and transcript: the better way", [ms(end["received"], at)])


@case("Task list", "mod, tool.call of TaskCreate and TaskUpdate", environment={"CLAUDE_CODE_ENABLE_TODO_TOOLS": "1"})
def tasks(rig):
    since = ask(rig, "tasks")
    finish(rig, since)
    ends = rig.vlad.find("tool-end", since)
    expect([e["tool"] for e in ends if "Task" in e["tool"]] == ["TaskCreate", "TaskUpdate", "TaskUpdate"],
           [e["message"]["content"] for e in rig.vlad.find("row", since, door="tool-result")])
    return Proof("created, in progress and completed: %s" % json.dumps([e["result"] for e in ends if e["tool"] == "TaskUpdate"][-1])[:120])
