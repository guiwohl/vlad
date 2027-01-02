import json
import os
import time

from case import Proof, expect
from cases_core import came, core_case, say, turn_over
from core_rig import until
from rig import CLAUDE

LIVE = r"FeedChanged.*Live|feed: Feed\.Live"
PLAIN = "NotOffered.*NoAgent"
ALIAS = """PS1='garden %% '
export PATH=$HOME/bin:$PATH
alias cc='claude --permission-mode manual --debug-file DEBUG'
"""


def shell_case(item, **rig):
    return core_case(item, starts=False, environment={"SHELL": "/usr/bin/zsh"}, **rig)


def in_a_shell(rig, screen="true"):
    os.makedirs(rig.home + "/bin")
    with open(rig.home + "/.zshrc", "w") as file:
        file.write(ALIAS.replace("DEBUG", rig.folder + "/debug.log"))
    with open(rig.home + "/bin/claude", "w") as file:
        file.write('#!/bin/bash\nexec %s "$@"\n' % CLAUDE)
    os.chmod(rig.home + "/bin/claude", 0o755)
    rig.vlad("config", "set", "agents.screen", screen)
    rig.start_the_core()
    rig.vlad("space", "add", "garden", rig.project)
    rig.tab = json.loads(rig.vlad("tab", "open", "garden", "--json"))["tab"]
    rig.follower = rig.follow()
    time.sleep(1)


def line(rig, text):
    since = rig.follower.mark()
    rig.vlad("tab", "send", str(rig.tab), text)
    return since


def stays_plain(rig, since, seconds=6):
    time.sleep(seconds)
    expect(not rig.follower.find(LIVE, since), rig.follower.find(LIVE, since)[:1])


@shell_case("Core: an alias typed in a shell")
def typed(rig):
    in_a_shell(rig)
    came(rig, line(rig, "cc"), LIVE)
    turn_over(rig, say(rig, "stream"))
    came(rig, line(rig, "/exit"), PLAIN)
    came(rig, line(rig, "claude --continue"), LIVE)
    until(lambda: "streamed-29" in rig.talk("show"), "the history")
    return Proof("live through an alias and a wrapper, plain when it ends, and live again with its history")


@shell_case("Core: a Claude in a shell with the setting off")
def switched_off(rig):
    in_a_shell(rig, "false")
    since = line(rig, "env | grep -c -e VLAD_FEED -e PLUGIN_DIRS > told.txt; cc")
    until(rig.agent, "the agent")
    stays_plain(rig, since)
    with open(rig.project + "/told.txt") as file:
        expect(file.read().strip() == "0", "the shell was given something")
    return Proof("nothing is given and nothing is heard")


@shell_case("Core: a Claude a script runs in a shell")
def scripted(rig):
    in_a_shell(rig)
    with open(rig.project + "/release.sh", "w") as file:
        file.write("claude -p hello > said.txt\n")
    stays_plain(rig, line(rig, "sh release.sh"))
    expect(rig.has("said.txt"), "it did not run")
    return Proof("it prints, and takes no screen")


@shell_case("Core: a second Claude in the same shell")
def second(rig):
    in_a_shell(rig)
    came(rig, line(rig, "cc"), LIVE)
    turn_over(rig, say(rig, "stream"))
    since = rig.follower.mark()
    rig.type("\x1a")
    came(rig, since, PLAIN)
    since = line(rig, "claude --permission-mode manual")
    came(rig, since, LIVE)
    time.sleep(3)
    expect("streamed-29" not in rig.talk("show"), "the screen of the first is shown")
    since = line(rig, "/exit")
    came(rig, since, PLAIN)
    came(rig, line(rig, "fg"), LIVE)
    until(lambda: "streamed-29" in rig.talk("show"), "the first one")
    return Proof("the screen belongs to the one in front, also after Ctrl+Z and fg")


@shell_case("Core: a Claude below tmux in a shell")
def below_tmux(rig):
    in_a_shell(rig)
    since = line(rig, "tmux -S %s/inner.sock -f /dev/null new-session cc-inner 2>/dev/null || tmux -S %s/inner.sock -f /dev/null new-session claude" % (rig.folder, rig.folder))
    stays_plain(rig, since, 8)
    rig.vlad("tab", "send", str(rig.tab), "/exit")
    return Proof("it works in its terminal, and takes no screen")
