import json
import os
import stat
import time

from case import Proof, ask, asked, case, decide, expect, finish, joined, ms, pieces, tool_end
from rig import CLAUDE
from terminal import Terminal


def writes(name):
    return [{"hooks": [{"type": "command", "command": "cat >> $CLAUDE_CONFIG_DIR/%s.log" % name}]}]


OWN = {
    "statusLine": {"type": "command", "command": "echo MY OWN STATUS LINE"},
    "hooks": {name: writes(name) for name in ("PreToolUse", "PermissionRequest", "Stop", "UserPromptSubmit")},
}
DECIDES = {"hookSpecificOutput": {"hookEventName": "PermissionRequest", "decision": {"behavior": "allow"}}}
OWN_DECISION = {"hooks": {"PermissionRequest": [{"hooks": [{"type": "command", "command": "echo '%s'" % json.dumps(DECIDES)}]}]}}


@case("Own status line and hooks of the person", "the person's settings.json beside the mod", person=OWN)
def own_settings(rig):
    rig.terminal.wait_for("MY OWN STATUS LINE")
    since, request = asked(rig, "bash")
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Bash")
    finish(rig, since)
    time.sleep(0.5)
    ran = sorted(name[:-4] for name in os.listdir(rig.config) if name.endswith(".log"))
    expect(ran == sorted(OWN["hooks"]), ran)
    return Proof("status line stays, all four hooks ran", [ms(done["received"], at)])


@case("A hook of the person that decides", "own hook raced with Vlad", person=OWN_DECISION)
def own_decision(rig):
    since = ask(rig, "bash")
    answered = rig.vlad.wait("request-answered", since=since)
    finish(rig, since)
    expect(answered["by"] == "own-hook" and rig.has("made.txt"), answered)
    return Proof("it decided, Vlad was told by whom")


@case("A plugin of the person with a mod of its own", "two --plugin-dir", flags=["--plugin-dir", "NEIGHBOUR"])
def own_plugin(rig):
    since = rig.mark()
    rig.terminal.submit("/greet")
    rig.terminal.wait_for("Hello from the neighbour")
    since = ask(rig, "stream")
    finish(rig, since)
    expect(len(pieces(rig, "text", since)) >= 28, "the feed suffers")
    return Proof("its command and its hook on turn.step work, the feed is whole")


@case("A folder that is not trusted yet", "mod, hello after the trust", trusted=False, starts=False)
def untrusted(rig):
    rig.start(ready=False)
    rig.terminal.wait_until(lambda screen: "trust" in screen.lower(), "the question about trust", 30)
    time.sleep(1.5)
    early = [event["kind"] for event in rig.vlad.events]
    expect("❯ No, exit" in rig.terminal.screen(), "another choice stands first")
    rig.terminal.press("Down")
    time.sleep(0.3)
    rig.terminal.press("Enter")
    at = time.time()
    hello = rig.vlad.wait("hello", timeout=30)
    since = ask(rig, "stream")
    finish(rig, since)
    return Proof("heard before the answer: %s; after it all works; its first choice is No, so Enter alone ends it" % (early or "nothing"), [ms(hello["received"], at)])


@case("The folder of the mod is read-only", "--plugin-dir", starts=False)
def read_only(rig):
    for folder, _, names in os.walk(rig.mod):
        for name in names:
            os.chmod(os.path.join(folder, name), stat.S_IRUSR)
        os.chmod(folder, stat.S_IRUSR | stat.S_IXUSR)
    try:
        rig.start()
        since = ask(rig, "stream")
        finish(rig, since)
        expect(len(pieces(rig, "text", since)) >= 28, "the feed suffers")
        return Proof("loads and works; nothing is written into it")
    finally:
        for folder, _, _ in os.walk(rig.mod):
            os.chmod(folder, stat.S_IRWXU)


@case("The mod is changed under a live session", "hot reload")
def reloaded(rig):
    first = rig.vlad.find("hello")[0]["epoch"]
    path = rig.mod + "/hooks/feed.js"
    with open(path) as file:
        text = file.read()
    with open(path, "w") as file:
        file.write(text + "\n")
    since = rig.mark()
    at = time.time()
    hello = rig.vlad.wait("hello", since=since)
    since = ask(rig, "stream")
    finish(rig, since)
    after = {event["epoch"] for event in rig.vlad.events[since:]}
    expect(after == {hello["epoch"]} and hello["epoch"] != first, after)
    return Proof("TRAP: loaded again by itself, a new epoch; give each version its own folder", [ms(hello["received"], at)])


@case("The owner of a tab", "VLAD_TERMINAL in the environment")
def owner(rig):
    folder = os.path.join(rig.folder, "second")
    os.makedirs(folder)
    command = [CLAUDE, "--plugin-dir", rig.mod, "--permission-mode", "manual"]
    second = Terminal(folder, command, rig.project, {**rig.environment, "VLAD_TERMINAL": "tab-8"})
    try:
        rig.vlad.wait("hello", timeout=30, terminal="tab-8")
        second.wait_for("❯")
        since = rig.mark()
        rig.terminal.submit("please scene:stream")
        second.submit("please scene:long")
        rig.vlad.wait("turn-end", since=since, terminal="tab-7")
        first = joined(pieces(rig, "text", since, terminal="tab-7"))
        other = joined(pieces(rig, "text", since, terminal="tab-8"))
        expect("part-" not in first and "streamed-" not in other and first and other, "mixed up")
        return Proof("two sessions in one folder at once, never mixed")
    finally:
        second.close()


@case("An agent started inside the agent", "the flag is not inherited", flags=["--allowedTools", "Bash"], starts=False)
def nested(rig):
    rig.api.scenes["nested"] = [[("tool", "Bash", {"command": "%s -p hello" % CLAUDE, "description": "Ask another"})]]
    rig.start()
    since = ask(rig, "nested")
    done = tool_end(rig, since, "Bash")
    expect("All done." in json.dumps(done["result"]), done)
    epochs = {event["epoch"] for event in rig.vlad.events}
    expect(len(epochs) == 1, epochs)
    return Proof("it ran and stayed silent, though it holds the same environment")


@case("A draft in the box when Vlad sends", "mod, prompt.read and prompt.fill, then paste")
def draft(rig):
    rig.terminal.type("half a thought")
    rig.terminal.wait_for("half a thought")
    at = time.time()
    kept = rig.vlad.carry_out("draft")["answer"]
    rig.vlad.carry_out("fill", text="")
    since = rig.mark()
    rig.terminal.submit("sent by Vlad")
    started = rig.vlad.wait("turn-start", since=since)
    rig.vlad.carry_out("fill", text=kept["text"])
    rig.terminal.wait_for("half a thought")
    expect(started["text"] == "sent by Vlad", started)
    return Proof("read, set aside, sent, put back", [ms(started["received"], at)])


@case("A long prompt of many lines", "bracketed paste")
def many_lines(rig):
    text = "\n".join("line %d with 'quotes' and \u00e7\u00e3o" % n for n in range(200))
    since = rig.mark()
    at = time.time()
    rig.terminal.submit(text)
    started = rig.vlad.wait("turn-start", since=since)
    expect(text in started["text"] and "<pasted_content" in started["text"], started["text"][-200:])
    return Proof("TRAP: whole, but the model reads it as <pasted_content>, not as the words of the person", [ms(started["received"], at)])


def send(rig, text):
    since = rig.mark()
    at = time.time()
    rig.vlad.carry_out("fill", text=text)
    rig.terminal.press("Enter")
    return since, at


@case("A long prompt, as words of the person", "mod, prompt.fill, then key Enter")
def long_prompt_filled(rig):
    texts = ["\n".join("line %d" % n for n in range(200)), "word " * 4000 + "end"]
    latencies = []
    for text in texts:
        since, at = send(rig, text)
        started = rig.vlad.wait("turn-start", since=since)
        row = rig.vlad.wait("row", since=since, door="prompt")
        finish(rig, since)
        latencies.append(ms(started["received"], at))
        expect(started["text"] == text and row["origin"] == {"kind": "composer"}, started["text"][:200])
    return Proof("200 lines and 20000 letters arrive unwrapped: the better way to send", latencies)


@case("Thirty prompts one after another", "mod, prompt.fill, then key Enter")
def thirty_prompts(rig):
    latencies = []
    for number in range(30):
        text = "prompt %d\nof many\nlines\nand\nmore" % number
        since, at = send(rig, text)
        started = rig.vlad.wait("turn-start", since=since)
        expect(started["text"] == text, started["text"])
        latencies.append(ms(started["received"], at))
        finish(rig, since)
    return Proof("30 of 30 arrived whole and in order", latencies)


@case("A prompt given by the mod itself", "mod, prompt.submit")
def prompt_by_mod(rig):
    since = rig.mark()
    rig.vlad.order("prompt", text="mind the roses")
    started = rig.vlad.wait("turn-start", since=since)
    expect("plugin sent a message" in started["text"], started["text"])
    return Proof("TRAP: the model is told that a plugin speaks, not the person; do not use it")


FALLBACK = ["SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "PermissionRequest", "MessageDisplay", "Stop"]


@case("Without the mod: hooks alone", "--settings hooks", mod=False, hooks=FALLBACK)
def hooks_alone(rig):
    rig.terminal.wait_for("? for shortcuts", 30)
    since = rig.mark()
    rig.terminal.submit("please scene:bash")
    request = rig.vlad.wait("settings-hook", since=since, name="PermissionRequest")
    at = time.time()
    rig.vlad.answer(request, {"behavior": "allow"})
    done = rig.vlad.wait("settings-hook", since=since, name="PostToolUse")
    rig.vlad.wait("settings-hook", since=since, name="Stop")
    expect(rig.has("made.txt"), "did not run")
    since = rig.mark()
    rig.terminal.submit("please scene:stream")
    rig.vlad.wait("settings-hook", since=since, name="MessageDisplay", where=lambda event: "streamed-29" in json.dumps(event["told"]))
    shown = rig.vlad.find("settings-hook", since, name="MessageDisplay")
    return Proof("permission answered; 30 pieces of text come as %d MessageDisplay hooks" % len(shown), [ms(done["received"], at)])


@case("Mods switched off by the person", "--safe-mode", flags=["--safe-mode"], starts=False)
def safe_mode(rig):
    rig.start(ready=False)
    rig.terminal.wait_for("? for shortcuts", 30)
    rig.terminal.submit("hello")
    rig.terminal.wait_for("All done.")
    expect(not rig.vlad.events, rig.vlad.events[:1])
    return Proof("no word from the mod within a whole turn: Vlad must show the terminal only")
