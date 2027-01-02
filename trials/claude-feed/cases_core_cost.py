import os
import time

from case import Proof, expect, ms
from cases_core import core_case, say, turn_over

BASH = ["--permission-mode", "manual", "--allowedTools", "Bash"]
TICKS = os.sysconf("SC_CLK_TCK")


def spent_ms(process):
    with open("/proc/%d/stat" % process) as file:
        parts = file.read().rsplit(")", 1)[1].split()
    return (int(parts[11]) + int(parts[12])) * 1000 / TICKS


def memory_kib(process):
    with open("/proc/%d/smaps_rollup" % process) as file:
        return next(int(line.split()[1]) for line in file if line.startswith("Pss:"))


def rest(rig, seconds):
    core, agent = rig.core.pid, rig.agent()[0]
    before = spent_ms(core), spent_ms(agent)
    time.sleep(seconds)
    return (spent_ms(core) - before[0]) / seconds, (spent_ms(agent) - before[1]) / seconds


@core_case("Core: the cost at rest with the feed")
def at_rest(rig):
    turn_over(rig, say(rig, "stream"))
    time.sleep(5)
    core, agent = rest(rig, 20)
    return Proof("core %.1f ms and agent %.1f ms of processor in a second, core holds %d KiB" % (core, agent, memory_kib(rig.core.pid)))


@core_case("Core: the cost at rest without it", screen=False)
def at_rest_without(rig):
    time.sleep(8)
    core, agent = rest(rig, 20)
    return Proof("core %.1f ms and agent %.1f ms of processor in a second, core holds %d KiB" % (core, agent, memory_kib(rig.core.pid)))


@core_case("Core: a conversation of 2 MB", flags=BASH)
def two_megabytes(rig):
    line = "x" * 96
    rig.api.scenes["big"] = [[("text", [(line + "\n") * 1050], 0)]]
    before = memory_kib(rig.core.pid)
    for _ in range(20):
        turn_over(rig, say(rig, "big"))
    time.sleep(2)
    held = memory_kib(rig.core.pid) - before
    at = time.time()
    shown = rig.talk("show")
    taken = ms(time.time(), at)
    expect(len(shown) < 1024 * 1024, len(shown))
    since = say(rig, "stream")
    turn_over(rig, since)
    late = []
    for number in range(1, 30):
        word = "streamed-%02d" % number
        late.append(ms(rig.follower.find(word, since)[0][0], rig.api.moment_sent(word)))
    return Proof("the core grew by %d KiB; the snapshot prints as %d KiB in %d ms; running text beside it" % (held, len(shown) // 1024, taken), late)
