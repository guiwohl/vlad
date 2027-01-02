import json
import os
import time

from case import Proof, expect
from cases_core import came, core_case
from cases_core_shell import LIVE, PLAIN, in_a_shell, line, shell_case
from core_rig import until

WITHOUT = "NotOffered.*StartedWithoutIt"


def began_without_the_screen(item, **rig):
    return core_case(item, screen=False, flags=["--permission-mode", "acceptEdits", "--allowedTools", "Bash", "Agent"], **rig)


def typed(rig, text):
    rig.type(text)
    time.sleep(0.4)
    rig.type("\r")


def session(rig):
    if not os.path.isdir(rig.claude_home + "/sessions"):
        return {}
    for name in os.listdir(rig.claude_home + "/sessions"):
        if name.endswith(".json"):
            with open(rig.claude_home + "/sessions/" + name) as file:
                return json.load(file)
    return {}


def stands(rig, status):
    until(lambda: session(rig).get("status") == status, "the status " + status)


def talked(rig):
    stands(rig, "idle")
    typed(rig, "please scene:stream")
    stands(rig, "busy")
    stands(rig, "idle")
    time.sleep(0.5)
    return session(rig)["sessionId"]


def turned_on(rig):
    rig.follower = rig.follow()
    since = rig.follower.mark()
    rig.vlad("config", "set", "agents.screen", "true")
    return since


def hindered(rig, obstacle):
    before = rig.agent()[0]
    told = rig.talk("reopen")
    expect("Obstacle." + obstacle in told, told)
    time.sleep(1)
    expect(rig.agent()[0] == before, "it was ended")


@began_without_the_screen("Core: a Claude that began without the screen is reopened")
def reopened(rig):
    conversation = talked(rig)
    before = rig.agent()[0]
    since = turned_on(rig)
    started = time.time()
    told = rig.talk("reopen")
    expect("Reopening.Reopened" in told, told)
    at, _ = came(rig, since, LIVE)
    until(lambda: "streamed-29" in rig.talk("show"), "the history")
    words = rig.agent()[1]
    expect(rig.agent()[0] != before and conversation in words and "acceptEdits" in words, words)
    expect(session(rig)["sessionId"] == conversation, "another conversation")
    told = rig.try_talk("reopen")
    expect(told.returncode == 1 and "already" in told.stderr, told.stderr)
    return Proof("same conversation and words, with its history; live after %.1f s" % (at - started))


@began_without_the_screen("Core: what is in the way of reopening")
def in_the_way(rig):
    talked(rig)
    turned_on(rig)
    rig.type("half a thought")
    time.sleep(0.5)
    hindered(rig, "UnsentWords")
    rig.type("\x15")
    rig.api.scenes["behind"] = [[("tool", "Bash", {"command": "sleep 6", "description": "Wait", "run_in_background": True})]]
    typed(rig, "please scene:behind")
    stands(rig, "shell")
    hindered(rig, "RunningCommands")
    stands(rig, "idle")
    typed(rig, "/model")
    stands(rig, "waiting")
    hindered(rig, "WaitingForThePerson")
    rig.type("\x1b")
    stands(rig, "idle")
    typed(rig, "please scene:stream")
    stands(rig, "busy")
    hindered(rig, "Working")
    return Proof("unsent words, commands behind, an open dialog and work each keep it as it is")


@began_without_the_screen("Core: reopened when it finishes")
def when_it_finishes(rig):
    talked(rig)
    since = turned_on(rig)
    typed(rig, "please scene:stream")
    stands(rig, "busy")
    told = rig.talk("reopen", "--when-it-rests")
    expect("WillFollow" in told, told)
    came(rig, since, LIVE)
    until(lambda: rig.talk("show").count("streamed-29") >= 2, "both answers")
    return Proof("the answer was finished first, then it came back with both")


@began_without_the_screen("Core: a Claude nothing was said to is reopened")
def empty(rig):
    stands(rig, "idle")
    time.sleep(1)
    since = turned_on(rig)
    told = rig.talk("reopen")
    expect("Reopening.Reopened" in told, told)
    came(rig, since, LIVE)
    return Proof("it begins anew, there was nothing to keep")


@began_without_the_screen("Core: a conversation that cannot come back is not lost")
def not_back(rig):
    conversation = talked(rig)
    turned_on(rig)
    records = []
    for folder, _, names in os.walk(rig.claude_home + "/projects"):
        records += [os.path.join(folder, name) for name in names if name == conversation + ".jsonl"]
    with open(records[0]) as file:
        kept = file.read()
    with open(records[0], "w") as file:
        file.write("")
    told = rig.talk("reopen")
    expect("Reopening.Reopened" in told, told)
    until(lambda: rig.agent() is None, "its end")
    time.sleep(2)
    expect(rig.agent() is None, "another conversation was begun")
    with open(records[0], "w") as file:
        file.write(kept)
    return Proof("the tab stands ended, and no other conversation is begun in its place")


@began_without_the_screen("Core: every session is reopened by one act")
def all_of_them(rig):
    talked(rig)
    first = rig.tab
    rig.vlad("tab", "open", "garden", "--agent", "claude")
    time.sleep(2)
    turned_on(rig)
    typed(rig, "please scene:stream")
    time.sleep(1)
    asked = rig.try_vlad("agents", "reopen")
    expect(asked.returncode == 1 and "1 session at rest would be reopened now, and 1 when they finish." in asked.stderr, asked.stderr)
    counted = json.loads(rig.vlad("agents", "reopen", "--yes", "--json"))
    expect(counted == {"at_rest": 1, "when_they_finish": 1, "left_alone": 0}, counted)
    for tab in (first, first + 1):
        rig.tab = tab
        until(lambda: "Feed.Live" in rig.talk("show"), "the screen of tab %d" % tab)
    expect("nothing to reopen" in rig.vlad("agents", "reopen"), "something is left")
    return Proof("one at rest at once, the one that worked when it had finished, and nothing is left")


@shell_case("Core: a Claude typed in a shell before the setting is reopened by it")
def through_the_shell(rig):
    in_a_shell(rig, "false")
    line(rig, "cc")
    until(rig.agent, "the agent")
    conversation = talked(rig)
    since = rig.follower.mark()
    rig.vlad("config", "set", "agents.screen", "true")
    told = rig.talk("reopen")
    expect("Reopening.Reopened" in told, told)
    came(rig, since, LIVE)
    until(lambda: "streamed-29" in rig.talk("show"), "the history")
    words = rig.agent()[1]
    expect(conversation in words and "manual" in words, words)
    since = line(rig, "/exit")
    came(rig, since, PLAIN)
    return Proof("the same shell, the words of its alias and the same conversation; plain again when it ends")
