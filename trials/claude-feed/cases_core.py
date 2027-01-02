import http.client
import os
import socket
import stat
import time
from concurrent.futures import ThreadPoolExecutor

from case import Proof, case, expect, ms
from core_rig import CoreRig


def core_case(item, **rig):
    return case(item, "the real core", kind=CoreRig, **rig)


def say(rig, scene):
    since = rig.follower.mark()
    rig.talk("say", "please scene:" + scene)
    return since


def asked(rig, scene):
    since = say(rig, scene)
    return since, rig.follower.wait("AskingOpened", since=since)


def turn_over(rig, since):
    return rig.follower.wait("TurnEnded", since=since)


def came(rig, since, pattern):
    return rig.follower.wait(pattern, since=since)


@core_case("Core: a living snapshot")
def living(rig):
    shown = rig.talk("show")
    for part in ("Feed.Live", "Mode.AskEach", "Kind.Claude", "claude-opus"):
        expect(part in shown, (part, shown))
    return Proof("live, with its session, model and mode")


@core_case("Core: running text and thoughts")
def running(rig):
    since = say(rig, "stream")
    turn_over(rig, since)
    pieces = rig.follower.find("TextAppended", since)
    late = []
    for number in range(1, 30):
        word = "streamed-%02d" % number
        told = rig.follower.find(word, since)
        expect(told, word)
        late.append(ms(told[0][0], rig.api.moment_sent(word)))
    shown = rig.talk("show")
    expect("Let me think slowly." in shown and "".join("streamed-%02d " % number for number in range(30)).strip() in shown, shown)
    expect(not rig.follower.find("Snapshot", since), "a whole snapshot was sent")
    return Proof("%d appends, no whole snapshot" % len(pieces), late)


@core_case("Core: tool calls, their results and the difference", flags=["--permission-mode", "acceptEdits", "--allowedTools", "Bash"])
def tools(rig):
    since = say(rig, "tools")
    turn_over(rig, since)
    shown = rig.talk("show")
    for part in ("echo hello from bash", "hello from bash", "new.txt", "fresh", "notes.txt", "Failed", "Tools are done."):
        expect(part in shown, (part, shown))
    return Proof("read, command, new file, edit and failure told")


@core_case("Core: allow")
def allow(rig):
    since, _ = asked(rig, "bash")
    at = time.time()
    rig.talk("allow")
    settled = came(rig, since, "AskingSettled")
    turn_over(rig, since)
    expect(rig.has("made.txt"), "did not run")
    return Proof("the command ran", [ms(settled[0], at)])


@core_case("Core: allow with words")
def allow_with_words(rig):
    since, _ = asked(rig, "bash")
    rig.talk("allow", "--remark", "Mind the thorns")
    turn_over(rig, since)
    expect(rig.has("made.txt") and rig.api.heard_by_model("Mind the thorns"), "words lost")
    return Proof("ran, and the model read the words")


@core_case("Core: refuse with words")
def refuse(rig):
    since, _ = asked(rig, "bash")
    rig.talk("refuse", "Use the shed")
    turn_over(rig, since)
    expect(not rig.has("made.txt") and rig.api.heard_by_model("Use the shed"), "not refused")
    return Proof("did not run, the model read the words")


@core_case("Core: refuse and stop")
def refuse_and_stop(rig):
    since, _ = asked(rig, "bash")
    rig.talk("refuse", "Stop here", "--stop")
    turn_over(rig, since)
    expect(not rig.has("made.txt") and "Activity.Idle" in rig.talk("show"), "goes on")
    return Proof("the turn is over")


@core_case("Core: allow by a standing rule")
def standing_rule(rig):
    since, _ = asked(rig, "bash")
    rig.talk("allow", "--rule", "1")
    turn_over(rig, since)
    came(rig, since, "ModeChanged")
    expect("Mode.AcceptChanges" in rig.talk("show"), rig.talk("show"))
    since = say(rig, "bash2")
    turn_over(rig, since)
    expect(rig.has("again.txt") and not rig.follower.find("AskingOpened", since), "asked again")
    return Proof("the rule holds, the changed mode is told")


@core_case("Core: two clients answer at once")
def two_answers(rig):
    since, _ = asked(rig, "bash")
    with ThreadPoolExecutor(2) as pool:
        yes = pool.submit(rig.try_talk, "allow")
        no = pool.submit(rig.try_talk, "refuse", "Not now")
        answers = [yes.result(), no.result()]
    turn_over(rig, since)
    won = [answer.returncode == 0 for answer in answers]
    expect(sorted(won) == [False, True] and rig.has("made.txt") == won[0], [answer.stderr for answer in answers])
    return Proof("one won, the other was told: %s" % answers[won.index(False)].stderr.strip())


@core_case("Core: answered in the terminal")
def answered_there(rig):
    since, _ = asked(rig, "bash")
    time.sleep(1.5)
    at = time.time()
    rig.type("1")
    settled = came(rig, since, "AskingSettled")
    expect("Terminal" in settled[1], settled[1])
    turn_over(rig, since)
    expect(rig.has("made.txt"), "did not run")
    return Proof("told that the terminal settled it", [ms(settled[0], at)])


@core_case("Core: questions, a choice and several")
def questions(rig):
    since, _ = asked(rig, "ask")
    rig.talk("reply", "1/0,1")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("Blue") and rig.api.heard_by_model("Apple, Pear"), "choices lost")
    return Proof("one colour and two fruits reached the model")


@core_case("Core: questions, own words")
def questions_in_words(rig):
    since, _ = asked(rig, "ask")
    rig.talk("reply", "Mauve please/1")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("Mauve please"), "words lost")
    return Proof("the words reached the model")


@core_case("Core: a plan approved", flags=["--permission-mode", "plan"])
def plan(rig):
    since, _ = asked(rig, "plan")
    expect("1. Dig" in rig.talk("show"), "no plan shown")
    rig.talk("allow", "--mode", "accept")
    turn_over(rig, since)
    expect("Mode.AcceptChanges" in rig.talk("show"), rig.talk("show"))
    return Proof("plan shown, mode is now accept")


@core_case("Core: say")
def say_idle(rig):
    at = time.time()
    since = say(rig, "stream")
    begun = came(rig, since, "stream")
    turn_over(rig, since)
    return Proof("taken and told", [ms(begun[0], at)])


@core_case("Core: say several lines")
def say_lines(rig):
    since = rig.follower.mark()
    rig.talk("say", "first line\nsecond \u00e9 line")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("first line\\nsecond"), "lines lost")
    return Proof("the lines arrived as one prompt")


@core_case("Core: say keeps the words in the terminal")
def say_keeps(rig):
    rig.type("half a thought")
    time.sleep(0.7)
    since = say(rig, "stream")
    turn_over(rig, since)
    expect(not rig.api.heard_by_model("half a thought"), "the draft was sent")
    since = rig.follower.mark()
    rig.vlad("tab", "send", str(rig.tab), " goes on")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("half a thought goes on"), "the draft was lost")
    return Proof("the draft was still in the box after it")


@core_case("Core: say while it works", flags=["--permission-mode", "manual", "--allowedTools", "Bash"])
def say_busy(rig):
    since = say(rig, "slow-tool")
    came(rig, since, "CallState.Running")
    rig.talk("say", "mind the roses")
    turn_over(rig, since)
    expect(rig.api.heard_by_model("mind the roses"), "not heard")
    return Proof("taken, and the model read it")


@core_case("Core: stop")
def stop(rig):
    since = say(rig, "long")
    came(rig, since, "part-003")
    at = time.time()
    rig.talk("stop")
    over = turn_over(rig, since)
    expect(rig.try_talk("stop").returncode == 1, "a second stop was taken")
    return Proof("over; stopping an idle agent is refused", [ms(over[0], at)])


@core_case("Core: change the mode")
def modes(rig):
    late = []
    for mode, told in (("accept", "AcceptChanges"), ("plan", "Planning"), ("auto", "Automatic"), ("ask", "AskEach")):
        at = time.time()
        rig.talk("mode", mode)
        late.append(ms(time.time(), at))
        expect("Mode." + told in rig.talk("show"), (mode, rig.talk("show")))
    refused = rig.try_talk("mode", "unrestricted")
    expect(refused.returncode == 1 and "Mode.AskEach" in rig.talk("show"), refused)
    return Proof("four modes; one that is not allowed: %s" % refused.stderr.strip(), late)


@core_case("Core: nobody but the agent is heard")
def foreign(rig):
    door = os.path.join(rig.runtime, "vlad", "feed-trial", "feed.sock")
    expect(stat.S_IMODE(os.stat(door).st_mode) == 0o600 and stat.S_IMODE(os.stat(os.path.dirname(door)).st_mode) == 0o700, "open to others")
    for method, path in (("POST", "/feed"), ("GET", "/orders"), ("GET", "/answer?request=1")):
        line = http.client.HTTPConnection("vlad")
        line.sock = socket.socket(socket.AF_UNIX)
        line.sock.settimeout(5)
        line.sock.connect(door)
        mark = "&" if "?" in path else "?"
        line.request(method, "%s%sepoch=mine&terminal=%d" % (path, mark, rig.tab), body='{"sequence":1,"at":1,"kind":"hello","session":"false"}' if method == "POST" else None)
        status = line.getresponse().status
        expect(status == 403, (path, status))
        line.close()
    expect('"false"' not in rig.talk("show") and "Feed.Live" in rig.talk("show"), "changed by a stranger")
    return Proof("0600 in 0700; feed, orders and answer give 403 to a stranger")


@core_case("Core: nothing of it in the logs")
def silent(rig):
    since = say(rig, "stream")
    turn_over(rig, since)
    journals = rig.journals()
    expect("scene:" not in journals and "streamed" not in journals, journals)
    return Proof("no word of the conversation there")


@core_case("Core: the setting is off", screen=False)
def off(rig):
    _, words = rig.agent()
    expect("--plugin-dir" not in words, words)
    expect("SettingIsOff" in rig.talk("show"), rig.talk("show"))
    expect(rig.try_talk("say", "hello").returncode == 1, "taken")
    with open("/proc/%d/environ" % rig.agent()[0]) as file:
        expect("VLAD_FEED_SOCKET" not in file.read(), "the variable was given")
    return Proof("no mod, no variable; the screen says why")


@core_case("Core: a file that is replaced unseen says so")
def replaced_unseen(rig):
    with open(rig.project + "/new.txt", "wb") as file:
        file.write(b"\x00\x01former")
    asked(rig, "write")
    expect("Former.NotShown" in rig.talk("show"), rig.talk("show"))
    rig.talk("refuse", "No")
    return Proof("the one who allows it learns that something is replaced")
