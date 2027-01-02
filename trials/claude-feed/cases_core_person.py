import json
import os
import re
import signal
import time

from case import Proof, expect, ms
from cases_core import asked, came, core_case, say, turn_over
from cases_person import OWN, OWN_DECISION
from cases_talk import MCP
from rig import CLAUDE, HERE

BASH = ["--permission-mode", "manual", "--allowedTools", "Bash"]


@core_case("Core: own status line and hooks of the person", person=OWN)
def own_settings(rig):
    since, _ = asked(rig, "bash")
    rig.talk("allow")
    turn_over(rig, since)
    time.sleep(0.5)
    ran = sorted(name[:-4] for name in os.listdir(rig.claude_home) if name.endswith(".log"))
    expect(ran == sorted(OWN["hooks"]) and rig.has("made.txt"), ran)
    return Proof("all four hooks ran beside the mod")


@core_case("Core: a hook of the person decides", person=OWN_DECISION)
def own_decision(rig):
    since = say(rig, "bash")
    turn_over(rig, since)
    expect(rig.has("made.txt") and "askings: []" in rig.talk("show"), rig.talk("show"))
    return Proof("it decided, and no question stays open")


@core_case("Core: a plugin of the person", flags=["--permission-mode", "manual", "--plugin-dir", "NEIGHBOUR"])
def own_plugin(rig):
    expect("name: greet" in rig.talk("commands"), "its command is not listed")
    rig.talk("run", "greet")
    since = say(rig, "stream")
    turn_over(rig, since)
    expect("streamed-29" in rig.talk("show"), "the feed suffers")
    return Proof("its command runs, the feed is whole")


@core_case("Core: a folder that is not trusted yet", trusted=False, starts=False)
def untrusted(rig):
    rig.start(ready=False)
    time.sleep(6)
    expect("Feed.Coming" in rig.talk("show"), rig.talk("show"))
    rig.type("\x1b[B")
    time.sleep(0.5)
    rig.type("\r")
    came(rig, 0, r"FeedChanged.*Live|feed: Feed\.Live")
    since = say(rig, "stream")
    turn_over(rig, since)
    return Proof("coming until the person trusts the folder in the terminal, live after it")


@core_case("Core: an agent inside the agent", flags=BASH)
def nested(rig):
    rig.api.scenes["nested"] = [[("tool", "Bash", {"command": "%s -p hello" % CLAUDE, "description": "Ask another"})]]
    since = say(rig, "nested")
    turn_over(rig, since)
    shown = rig.talk("show")
    expect("All done." in shown and not rig.follower.find("Snapshot", since) and shown.count("Speaker.Person") == 1, shown)
    return Proof("it ran and did not disturb the conversation")


@core_case("Core: mods switched off by the person", flags=["--permission-mode", "manual", "--safe-mode"], starts=False)
def safe_mode(rig):
    rig.start(ready=False)
    at = time.time()
    told = rig.follower.wait("FeedChanged.*NotOffered", 45)
    expect("AgentRefusesIt" in told[1], told)
    return Proof("not offered, with the reason, after %d s" % (told[0] - at))


@core_case("Core: tools of an MCP server and skills", starts=False)
def borrowed_tools(rig):
    path = rig.folder + "/mcp.json"
    with open(path, "w") as file:
        file.write(MCP.replace("HERE", HERE))
    rig.flags += ["--mcp-config", path]
    rig.start()
    since, _ = asked(rig, "mcp")
    rig.talk("allow")
    turn_over(rig, since)
    since = say(rig, "skill")
    turn_over(rig, since)
    shown = rig.talk("show")
    told = re.findall(r"Content\.Call .*?CallState\.\w+ .{0,160}", shown)
    expect("watered roses" in shown and "server: garden" in shown and "simplify" in shown, "\n".join(told))
    return Proof("told like any other tool")


@core_case("Core: an error of the service")
def service(rig):
    since = say(rig, "refused")
    over = turn_over(rig, since)
    expect("TurnEnding.Failed" in over[1] and "made-up refusal" in rig.talk("show"), rig.talk("show"))
    return Proof("the turn is told as failed, with the words of the service")


@core_case("Core: usage, context and cost")
def usage(rig):
    since = say(rig, "stream")
    told = came(rig, since, "UsageChanged")
    expect("context_tokens: 1500" in told[1] and "cost_in_microdollars: 0" not in told[1], told)
    return Proof("context, window and cost")


@core_case("Core: a mention of a file")
def mention(rig):
    since = rig.follower.mark()
    rig.talk("say", "look at @notes.txt please")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("1\\tone\\n2\\ttwo") or rig.api.heard_by_model("one\\ntwo\\nthree"), "content lost")
    return Proof("the content of the file reached the model")


@core_case("Core: a shell line in the terminal")
def shell(rig):
    since = rig.follower.mark()
    rig.type("!")
    time.sleep(0.3)
    rig.vlad("tab", "send", str(rig.tab), "echo from-shell")
    came(rig, since, "from-shell")
    return Proof("told")


@core_case("Core: a plan sent back", flags=["--permission-mode", "plan"])
def plan_sent_back(rig):
    since, _ = asked(rig, "plan")
    rig.talk("refuse", "Dig deeper")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("Dig deeper") and "Mode.Planning" in rig.talk("show"), rig.talk("show"))
    return Proof("still planning, the model read the words")


@core_case("Core: two requests in a row")
def two_requests(rig):
    since, _ = asked(rig, "two")
    rig.talk("allow")
    came(rig, since, "AskingSettled")
    rig.follower.wait("AskingOpened.*touch b.txt", since=since)
    rig.talk("refuse", "Only one")
    turn_over(rig, since)
    expect(rig.has("a.txt") and not rig.has("b.txt"), "answers mixed up")
    return Proof("each bound to its own call, first allowed, second refused")


@core_case("Core: views that open late")
def late_views(rig):
    since = say(rig, "stream")
    came(rig, since, "streamed-08")
    second = rig.follow()
    second.wait("streamed-01")
    second.wait("TurnEnded")
    since, _ = asked(rig, "bash")
    third = rig.follow()
    third.wait("askings: .Asking")
    rig.talk("refuse", "No")
    third.wait("AskingSettled")
    return Proof("in the midst of a stream and with a question open: what was, then what comes")


@core_case("Core: thirty prompts, and a long one")
def thirty(rig):
    late = []
    for number in range(30):
        text = "prompt %d\nof many\nlines" % number
        since = rig.follower.mark()
        at = time.time()
        rig.talk("say", text)
        late.append(ms(time.time(), at))
        turn_over(rig, since)
        expect(rig.api.heard_by_model("prompt %d\\nof many\\nlines" % number), number)
    since = rig.follower.mark()
    rig.talk("say", "word " * 4000 + "end")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("word word end") and not rig.api.heard_by_model("<pasted_content"), "wrapped")
    return Proof("all whole and in order; 20000 letters arrive as the person's words", late)


@core_case("Core: a crash of the agent, then resume", flags=["--permission-mode", "acceptEdits", "--allowedTools", "Bash"])
def crash(rig):
    since = say(rig, "tools")
    turn_over(rig, since)
    time.sleep(0.5)
    session = re.search(r"SessionId \{ text: ([^ ]+)", rig.talk("show")).group(1)
    since = rig.follower.mark()
    os.kill(rig.agent()[0], signal.SIGKILL)
    lost = came(rig, since, "FeedChanged.*Lost")
    rig.open_claude("--resume", session)
    came(rig, 0, "Tools are done.")
    return Proof("told as lost; the resumed one gives the history")
