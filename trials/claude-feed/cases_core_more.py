import re
import time

from case import Proof, expect, ms
from cases_core import asked, came, core_case, say, turn_over

BASH = ["--permission-mode", "manual", "--allowedTools", "Bash"]


def chat(rig, words):
    since = rig.follower.mark()
    rig.talk("say", words)
    turn_over(rig, since)
    return since


def ids_of(shown, content):
    return re.findall(r"entry: EntryId \{ text: ([^ ]+) \}, at: [^}]+\}, content: Content\." + content, shown)


@core_case("Core: change the model")
def model(rig):
    chat(rig, "hello")
    at = time.time()
    rig.talk("model", "sonnet")
    taken = ms(time.time(), at)
    expect("claude-sonnet" in rig.talk("show"), rig.talk("show"))
    refused = rig.try_talk("model", "nonsense")
    expect(refused.returncode == 1 and "nonsense" in refused.stderr, refused)
    return Proof("taken and shown; one that is not offered: %s" % refused.stderr.strip(), [taken])


@core_case("Core: change the effort")
def effort(rig):
    rig.talk("effort", "high")
    expect("effort: Option.Some { value: high }" in rig.talk("show"), rig.talk("show"))
    refused = rig.try_talk("effort", "nonsense")
    expect(refused.returncode == 1 and "nonsense" in refused.stderr and "value: high" in rig.talk("show"), refused)
    return Proof("taken and shown; one that there is not: %s" % refused.stderr.strip())


@core_case("Core: the choices")
def choices(rig):
    told = rig.talk("choices")
    expect("name: haiku" in told and "efforts: [auto, low" in told and "Mode.Planning" in told and "Unrestricted" not in told and "dontAsk" not in told, told)
    return Proof("models with efforts, and only the modes that can be reached")


@core_case("Core: the commands, and running one")
def commands(rig):
    told = rig.talk("commands")
    expect("name: compact" in told and "Place.InTheTerminal" in told, told[:500])
    since = rig.follower.mark()
    rig.talk("run", "permissions")
    came(rig, since, "PanelChanged.*OpenInTerminal")
    since = rig.follower.mark()
    rig.type("\x1b")
    came(rig, since, "PanelChanged.*Closed")
    refused = rig.try_talk("run", "nonsense")
    expect(refused.returncode == 1, refused)
    return Proof("listed; a panel in the terminal is told as open and as closed; %s" % refused.stderr.strip())


@core_case("Core: the draft in the terminal")
def draft(rig):
    rig.talk("draft", "half a thought")
    expect("half a thought" in rig.talk("draft"), rig.talk("draft"))
    return Proof("set and read")


@core_case("Core: a question aside")
def aside(rig):
    chat(rig, "hello")
    before = rig.talk("show").split("newest:")[1].split("subagents:")[0]
    told = rig.talk("aside", "what is this about")
    expect("All done." in told and rig.talk("show").split("newest:")[1].split("subagents:")[0] == before, told)
    return Proof("answered, no trace in the conversation")


@core_case("Core: compaction")
def compaction(rig):
    chat(rig, "first")
    chat(rig, "second")
    since = rig.follower.mark()
    at = time.time()
    rig.talk("compact")
    came(rig, since, "Activity.Compacting")
    done = came(rig, since, "Content.Compacted")
    came(rig, since, "Activity.Idle")
    return Proof("begin, summary and end told", [ms(done[0], at)])


@core_case("Core: rewind the conversation")
def rewind(rig):
    chat(rig, "first thing")
    chat(rig, "second thing")
    prompts = ids_of(rig.talk("show"), "Prompt")
    at = time.time()
    rig.talk("rewind", prompts[1])
    taken = ms(time.time(), at)
    shown = rig.talk("show")
    expect("first thing" in shown and "second thing" not in shown, shown)
    chat(rig, "third thing")
    last = str(rig.api.requests[-1]["body"]["messages"])
    expect("first thing" in last and "second thing" not in last, "the model still holds it")
    return Proof("the conversation and the model forgot the second prompt", [taken])


@core_case("Core: pages and whole texts", flags=BASH)
def pages(rig):
    rig.api.scenes["much"] = [[("tool", "Bash", {"command": "seq 1 6000", "description": "Count"})]]
    chat(rig, "scene:much")
    for number in range(22):
        chat(rig, "prompt %d" % number)
    shown = rig.talk("show")
    earlier = int(re.search(r"earlier: (\d+) \}, subagents", shown).group(1))
    expect(earlier == 10 and "scene:much" not in shown, earlier)
    page = rig.talk("earlier", re.search(r"newest: Page \{ entries: \[Entry \{ entry: EntryId \{ text: ([^ ]+)", shown).group(1))
    expect("scene:much" in page and "earlier: 0" in page, page[:300])
    call = ids_of(page, "Call")[0]
    whole = rig.talk("text", call, "output", "0")
    expect("\n3000\n" in whole and "\n3000\n" not in page, whole[:200])
    return Proof("60 entries first, 10 more by a page; a long output cut and then read whole")


@core_case("Core: a subagent", flags=BASH)
def subagent(rig):
    since = say(rig, "agent")
    came(rig, since, "SubagentBegan")
    came(rig, since, "TextAppended.*Thread.Subagent")
    came(rig, since, "SubagentEnded.*The child is done")
    turn_over(rig, since)
    shown = rig.talk("show")
    expect("echo from the child" in shown.split("subagents:")[1] and "scene:child" not in shown.split("subagents:")[0].split("Content.Prompt")[1], shown)
    return Proof("its own thread with text and calls, its end and report")


@core_case("Core: a subagent asks")
def subagent_asks(rig):
    since, opened = asked(rig, "agent-asks")
    expect("Thread.Subagent" in opened[1], opened)
    rig.talk("allow")
    came(rig, since, "SubagentEnded")
    expect(rig.has("child.txt"), "did not run")
    return Proof("told whose request it is, allowed")


@core_case("Core: stop one subagent", flags=BASH)
def stop_subagent(rig):
    rig.api.scenes["child"] = rig.api.scenes["long"]
    since = say(rig, "agent-behind")
    begun = came(rig, since, "SubagentBegan")
    came(rig, since, "part-003")
    rig.talk("stop-subagent", re.search(r"SubagentId \{ text: ([^ ]+)", begun[1]).group(1))
    came(rig, since, "SubagentEnded.*Stopped")
    return Proof("stopped alone")


@core_case("Core: work in the background", flags=BASH)
def work(rig):
    since = say(rig, "behind")
    began = came(rig, since, "WorksChanged.*sleep 3")
    came(rig, since, r"WorksChanged \{ works: \[\]")
    came(rig, since, "Speaker.Notice")
    since = say(rig, "behind")
    began = came(rig, since, "WorksChanged.*sleep 3")
    turn_over(rig, since)
    rig.talk("stop-work", re.search(r"WorkId \{ text: ([^ ]+)", began[1]).group(1))
    came(rig, since, r"WorksChanged \{ works: \[\]")
    return Proof("begun and ended told; another one stopped alone")


@core_case("Core: the list of tasks", environment={"CLAUDE_CODE_ENABLE_TODO_TOOLS": "1"})
def tasks(rig):
    since = say(rig, "tasks")
    for state in ("Pending", "Doing", "Done"):
        came(rig, since, "TasksChanged.*Dig the bed.*TaskState." + state)
    return Proof("made, begun and done")


@core_case("Core: say a command that opens a panel")
def say_panel(rig):
    late = []
    for command in ("/permissions", "/help", "/config"):
        since = rig.follower.mark()
        at = time.time()
        rig.talk("say", command)
        late.append(ms(time.time(), at))
        came(rig, since, "PanelChanged.*OpenInTerminal")
        while "Panel.OpenInTerminal" in rig.talk("show"):
            rig.type("\x1b")
            time.sleep(0.3)
    rig.talk("draft", "half a thought")
    since = rig.follower.mark()
    rig.talk("say", "/permissions")
    came(rig, since, "PanelChanged.*OpenInTerminal")
    rig.type("\x1b")
    came(rig, since, "PanelChanged.*Closed")
    expect("half a thought" in rig.talk("draft"), rig.talk("draft"))
    rig.talk("draft", "")
    turn_over(rig, say(rig, "stream"))
    return Proof("taken when the panel opens, the draft stays, and the next words are taken after it", late)


@core_case("Core: say a command that only answers")
def say_answering(rig):
    late = []
    for command in ("/effort high", "/clear"):
        at = time.time()
        rig.talk("say", command)
        late.append(ms(time.time(), at))
        time.sleep(1)
    turn_over(rig, say(rig, "stream"))
    return Proof("/effort and /clear are taken", late)
