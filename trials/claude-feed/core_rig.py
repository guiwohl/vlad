import json
import os
import re
import shutil
import signal
import subprocess
import tempfile
import threading
import time

from mock_api import MockApi
from rig import CLAUDE, HERE, refuse_what_others_own
from scenes import scenes_in
from terminal import end

VLAD = os.environ.get("VLAD_UNDER_TEST", os.path.join(HERE, "..", "..", "build", "vlad"))
INSTANCE = "feed-trial"


class CoreRig:
    def __init__(self, screen=True, flags=(), environment=None, person=None, trusted=True):
        self.folder = tempfile.mkdtemp(prefix="cf-", dir=os.environ.get("TRIAL_FOLDER"))
        refuse_what_others_own(self.folder)
        self.project = os.path.join(self.folder, "garden")
        self.home = os.path.join(self.folder, "home")
        self.claude_home = os.path.join(self.home, ".claude")
        self.runtime = os.path.join(self.folder, "run")
        self.state = os.path.join(self.folder, "state")
        for folder in (self.project, self.claude_home, self.state):
            os.makedirs(folder)
        os.makedirs(self.runtime, 0o700)
        with open(os.path.join(self.project, "notes.txt"), "w") as file:
            file.write("one\ntwo\nthree\n")
        with open(os.path.join(self.claude_home, ".claude.json"), "w") as file:
            json.dump({"hasCompletedOnboarding": True, "theme": "dark", "projects": {self.project: {"hasTrustDialogAccepted": trusted}}}, file)
        with open(os.path.join(self.claude_home, "settings.json"), "w") as file:
            json.dump(person or {}, file)
        shutil.copytree(os.path.join(HERE, "neighbour"), os.path.join(self.folder, "neighbour"))
        self.api = MockApi(scenes_in(self.project))
        self.environment = {
            "PATH": "/usr/bin:/bin", "HOME": self.home, "SHELL": "/bin/sh", "CLAUDE_CONFIG_DIR": self.claude_home,
            "CODEX_HOME": self.home + "/.codex", "TERM": "xterm-256color", "LANG": "C.UTF-8", "TMPDIR": self.folder,
            "CLAUDE_CODE_TMPDIR": self.folder, "XDG_CONFIG_HOME": self.home + "/.config", "XDG_RUNTIME_DIR": self.runtime,
            "XDG_STATE_HOME": self.state, "XDG_DATA_HOME": self.home + "/.local/share", "XDG_CACHE_HOME": self.home + "/.cache",
            "ANTHROPIC_BASE_URL": self.api.address, "ANTHROPIC_AUTH_TOKEN": "made-up-local-token",
            "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1", "DISABLE_UPDATES": "1", "DISABLE_INSTALLATION_CHECKS": "1",
            "VLAD_INSTANCE": INSTANCE, **(environment or {}),
        }
        self.program = VLAD
        self.screen = screen
        given = list(flags) or ["--permission-mode", "manual"]
        self.flags = [flag.replace("HERE", HERE).replace("NEIGHBOUR", self.folder + "/neighbour") for flag in given]
        self.core = None
        self.followers = []

    def start(self, ready=True):
        if self.screen:
            self.vlad("config", "set", "agents.screen", "true")
        self.start_the_core()
        self.vlad("space", "add", "garden", self.project)
        self.open_claude(ready=ready)
        return self

    def lose_the_core(self):
        os.kill(self.core.pid, signal.SIGKILL)
        self.core.wait(10)

    def start_the_core(self):
        self.core = subprocess.Popen([self.program, "core", "run"], env=self.environment, cwd=self.project, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        until(lambda: self.try_vlad("core", "status").returncode == 0, "the core to answer")

    def open_claude(self, *flags, ready=True):
        self.vlad("config", "set", "agents.claude_command", ",".join([CLAUDE, "--debug-file", self.folder + "/debug.log", *self.flags, *flags]))
        self.tab = json.loads(self.vlad("tab", "open", "garden", "--agent", "claude", "--json"))["tab"]
        if not ready:
            self.follower = self.follow()
        elif self.screen:
            self.follower = self.live()
        else:
            until(self.agent, "the agent to start")

    def try_vlad(self, *words):
        return subprocess.run([VLAD, *words], env=self.environment, cwd=self.project, capture_output=True, text=True, timeout=30)

    def vlad(self, *words):
        done = self.try_vlad(*words)
        if done.returncode != 0:
            raise AssertionError("vlad %s: %s" % (" ".join(words), done.stderr.strip()))
        return done.stdout.strip()

    def talk(self, action, *words):
        return self.vlad("conversation", action, str(self.tab), *words)

    def try_talk(self, action, *words):
        return self.try_vlad("conversation", action, str(self.tab), *words)

    def type(self, text):
        self.vlad("tab", "send", str(self.tab), text, "--no-enter")

    def follow(self):
        follower = Follower([VLAD, "conversation", "follow", str(self.tab)], self.environment)
        self.followers.append(follower)
        return follower

    def live(self):
        follower = self.follow()
        follower.wait(r"feed: Feed\.Live|FeedChanged.*Live", 40)
        return follower

    def agent(self):
        for process in os.listdir("/proc"):
            if not process.isdigit():
                continue
            try:
                with open("/proc/%s/cmdline" % process, "rb") as file:
                    words = file.read().split(b"\0")
                if words[0].decode() == CLAUDE and (self.folder + "/debug.log").encode() in words:
                    return int(process), [word.decode() for word in words if word]
            except OSError:
                continue
        return None

    def has(self, name):
        return os.path.exists(os.path.join(self.project, name))

    def journals(self):
        found = ""
        for folder, _, names in os.walk(self.state):
            for name in names:
                if name.endswith(".log"):
                    with open(os.path.join(folder, name), errors="replace") as file:
                        found += file.read()
        return found

    def close(self):
        for follower in self.followers:
            follower.close()
        if self.core:
            self.try_vlad("core", "stop", "--stop-working-agents")
            try:
                self.core.wait(10)
            except subprocess.TimeoutExpired:
                end(self.core.pid)
        self.api.close()
        if not os.environ.get("KEEP_TRIAL"):
            shutil.rmtree(self.folder, ignore_errors=True)


class Follower:
    def __init__(self, command, environment):
        self.lines = []
        self.news = threading.Condition()
        self.process = subprocess.Popen(command, env=environment, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
        threading.Thread(target=self.read, daemon=True).start()

    def read(self):
        for line in self.process.stdout:
            with self.news:
                self.lines.append((time.time(), line.rstrip("\n")))
                self.news.notify_all()

    def mark(self):
        return len(self.lines)

    def find(self, pattern, since=0):
        return [(at, line) for at, line in self.lines[since:] if re.search(pattern, line)]

    def wait(self, pattern, timeout=20, since=0):
        limit = time.time() + timeout
        with self.news:
            while True:
                found = self.find(pattern, since)
                if found:
                    return found[0]
                if not self.news.wait(max(0, limit - time.time())):
                    told = "\n".join(line[:600] for _, line in self.lines[-25:])
                    raise AssertionError("waited %ss for %r\n%s" % (timeout, pattern, told))

    def close(self):
        if self.process.poll() is None:
            self.process.terminate()
            self.process.wait(5)


def until(holds, what, timeout=20):
    limit = time.time() + timeout
    while time.time() < limit:
        if holds():
            return
        time.sleep(0.05)
    raise AssertionError("waited %ss for %s" % (timeout, what))
