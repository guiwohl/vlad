import re
import time

from case import Proof, expect
from cases_core import came, core_case, say, turn_over
from core_rig import until

BASH = ["--permission-mode", "manual", "--allowedTools", "Bash"]
AT_WORK = "SubagentState.Working"


def helpers(rig):
    return rig.talk("show").split("subagents:")[1].split("askings:")[0]


def over(rig):
    until(lambda: "SubagentState.Ended" in helpers(rig) and AT_WORK not in helpers(rig), "the end of the helper")


@core_case("Core: a helper that goes on after its end", flags=BASH)
def goes_on(rig):
    since = say(rig, "agent")
    came(rig, since, "SubagentBegan.*Look around")
    came(rig, since, "SubagentEnded")
    over(rig)
    time.sleep(2)
    since = say(rig, "agent-again")
    came(rig, since, "SubagentBegan.*" + AT_WORK)
    expect(AT_WORK in helpers(rig) and "Look around" in helpers(rig), helpers(rig))
    came(rig, since, "SubagentEnded.*The child is done")
    over(rig)
    expect(len(re.findall(r"begun_by:", helpers(rig))) == 1, helpers(rig))
    return Proof("at work, over, at work again under its name, and over")


@core_case("Core: a helper that goes on after the session was taken up again", flags=BASH)
def after_the_session(rig):
    since = say(rig, "agent")
    came(rig, since, "SubagentEnded")
    over(rig)
    time.sleep(2)
    rig.vlad("tab", "close", str(rig.tab), "--stop-work")
    rig.open_claude("--continue")
    time.sleep(1)
    since = say(rig, "agent-again")
    begun = came(rig, since, "SubagentBegan.*" + AT_WORK)
    expect(re.search(r'description: "?\w', begun[1]), begun)
    came(rig, since, "SubagentEnded.*The child is done")
    over(rig)
    return Proof("unknown before, at work with a name, and over")
