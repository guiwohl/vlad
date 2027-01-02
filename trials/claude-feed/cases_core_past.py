import os
import re
import shutil
import time

from case import Proof, expect, ms
from cases_core import asked, came, core_case, say, turn_over
from core_rig import VLAD, until


def entries_in(shown):
    return re.findall(r"content: Content\.(\w+)", shown)


def lasting(shown):
    return [part for part in shown.split("Entry { ") if "Content." in part]


@core_case("Core: the core is lost in the midst of a turn")
def core_lost(rig):
    since = say(rig, "stream")
    turn_over(rig, since)
    before = lasting(rig.talk("show"))
    since, _ = asked(rig, "bash")
    rig.lose_the_core()
    time.sleep(1)
    rig.start_the_core()
    rig.follower = rig.live()
    came(rig, 0, "askings: \\[Asking")
    after = lasting(rig.talk("show"))
    expect(after[:len(before) - 1] == before[:-1], "the past changed\n%s\n%s" % ("\n".join(before), "\n".join(after)))
    since = rig.follower.mark()
    rig.talk("allow")
    turn_over(rig, since)
    expect(rig.has("made.txt"), "did not run")
    return Proof("%d entries came back as they were, and the open request could be allowed" % len(before))


@core_case("Core: a session that is taken up again", flags=["--permission-mode", "acceptEdits", "--allowedTools", "Bash"])
def taken_up(rig):
    since = say(rig, "tools")
    turn_over(rig, since)
    before = entries_in(rig.talk("show"))
    rig.vlad("tab", "close", str(rig.tab), "--stop-work")
    rig.open_claude("--continue")
    came(rig, 0, "Tools are done.")
    shown = rig.talk("show")
    expect(entries_in(shown) == before, (before, entries_in(shown)))
    expect("hello from bash" in shown and "former: Former.NotThere" in shown and "unix_milliseconds: 0 }" not in shown, shown)
    return Proof("the same %d entries with their times" % len(before))


@core_case("Core: a very long conversation comes back", flags=["--permission-mode", "manual", "--allowedTools", "Bash"])
def very_long(rig):
    rig.api.scenes["big"] = [[("text", [("y" * 99 + "\n") * 1500], 0)]]
    for _ in range(30):
        turn_over(rig, say(rig, "big"))
    rig.vlad("tab", "close", str(rig.tab), "--stop-work")
    rig.open_claude("--continue")
    for _ in range(30):
        turn_over(rig, say(rig, "big"))
    turn_over(rig, say(rig, "stream"))
    rig.lose_the_core()
    rig.start_the_core()
    rig.follower = rig.live()
    came(rig, 0, "streamed-29")
    time.sleep(4)
    renewed = len(rig.follower.find("Snapshot.*Feed.Live"))
    expect(renewed <= 2, "\n".join("%.2f %s" % (at, line[:330] + " ... " + line[line.find("earlier:"):][:60]) for at, line in rig.follower.lines if re.match(r"\d{13} ", line)))
    turn_over(rig, say(rig, "stream"))
    return Proof("9 MB in two lives: the newest came back once, and it goes on")


@core_case("Core: the core is renewed in its place", starts=False)
def renewed_in_place(rig):
    rig.program = rig.folder + "/programs/vlad"
    os.makedirs(os.path.dirname(rig.program))
    shutil.copy2(VLAD, rig.program)
    rig.start()
    turn_over(rig, say(rig, "stream"))
    before = lasting(rig.talk("show"))
    shutil.copy2(VLAD, rig.program + ".new")
    os.utime(rig.program + ".new")
    at = time.time()
    os.replace(rig.program + ".new", rig.program)
    until(lambda: not os.readlink("/proc/%d/exe" % rig.core.pid).endswith("(deleted)"), "the core to become the new program", 60)
    taken = ms(time.time(), at)
    rig.follower = rig.live()
    came(rig, 0, "streamed-29")
    expect(lasting(rig.talk("show"))[:len(before) - 1] == before[:-1], "the past changed")
    turn_over(rig, say(rig, "stream"))
    return Proof("the same process as a new program, the same entries, and it goes on", [taken])


@core_case("Core: the conversation is cleared")
def cleared(rig):
    since = say(rig, "stream")
    turn_over(rig, since)
    since = rig.follower.mark()
    rig.vlad("tab", "send", str(rig.tab), "/clear")
    came(rig, since, "Snapshot")
    time.sleep(1)
    shown = rig.talk("show")
    expect("streamed-01" not in shown, shown)
    since = say(rig, "stream")
    turn_over(rig, since)
    return Proof("it begins anew and goes on")
