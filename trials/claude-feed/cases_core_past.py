import re
import time

from case import Proof, expect
from cases_core import asked, came, core_case, say, turn_over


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
