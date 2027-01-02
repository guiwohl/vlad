import glob
import json
import os
import shutil
import tempfile

from mock_api import MockApi
from scenes import scenes_in
from terminal import Terminal
from vlad_side import VladSide

HERE = os.path.dirname(os.path.abspath(__file__))
CLAUDE = os.environ.get("CLAUDE_UNDER_TEST", "/usr/lib/claude-code/claude")


class Rig:
    def __init__(self, mod=True, hooks=(), flags=(), person=None, trusted=True, environment=None):
        self.folder = tempfile.mkdtemp(prefix="cf-", dir=os.environ.get("TRIAL_FOLDER"))
        refuse_what_others_own(self.folder)
        self.project = os.path.join(self.folder, "garden")
        self.home = os.path.join(self.folder, "home")
        self.config = os.path.join(self.home, ".claude")
        self.flags = [flag.replace("HERE", HERE).replace("NEIGHBOUR", self.folder + "/neighbour") for flag in flags]
        self.with_mod = mod
        self.hooks = list(hooks)
        os.makedirs(self.config)
        os.makedirs(self.project)
        self.write("notes.txt", "one\ntwo\nthree\n")
        self.api = MockApi(scenes_in(self.project))
        self.vlad = VladSide(os.path.join(self.folder, "feed.sock"))
        self.mod = os.path.join(self.folder, "mod")
        shutil.copytree(os.path.join(HERE, "mod"), self.mod)
        shutil.copytree(os.path.join(HERE, "neighbour"), os.path.join(self.folder, "neighbour"))
        trust = {"hasTrustDialogAccepted": True} if trusted else {}
        self.keep(".claude.json", {"hasCompletedOnboarding": True, "theme": "dark", "projects": {self.project: trust}})
        if person:
            self.keep("settings.json", person)
        self.environment = {
            "PATH": "/usr/bin:/bin", "HOME": self.home, "CLAUDE_CONFIG_DIR": self.config, "TERM": "xterm-256color",
            "LANG": "C.UTF-8", "TMPDIR": self.folder, "CLAUDE_CODE_TMPDIR": self.folder, "XDG_CONFIG_HOME": self.home + "/.config", "XDG_RUNTIME_DIR": self.folder,
            "ANTHROPIC_BASE_URL": self.api.address, "ANTHROPIC_AUTH_TOKEN": "made-up-local-token",
            "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1", "DISABLE_UPDATES": "1", "DISABLE_INSTALLATION_CHECKS": "1",
            "VLAD_FEED_SOCKET": self.vlad.path, "VLAD_TERMINAL": "tab-7", "VLAD_INSTANCE": "claude-feed-trial",
            **(environment or {}),
        }
        self.terminal = None

    def start(self, *more, ready=True):
        given = ["--plugin-dir", self.mod] if self.with_mod else []
        if self.hooks:
            given += ["--settings", self.settings_with_hooks()]
        command = [CLAUDE, *given, "--debug-file", os.path.join(self.folder, "debug.log"), *self.flags, *more]
        self.terminal = Terminal(self.folder, command, self.project, self.environment)
        if ready and self.with_mod:
            self.vlad.wait("hello", timeout=30)
        if ready:
            self.terminal.wait_for("❯", 30)
        return self

    def settings_with_hooks(self):
        hook = {"type": "command", "command": "python3 -I %s/settings_hook.py" % HERE, "timeout": 600}
        path = os.path.join(self.folder, "vlad-settings.json")
        with open(path, "w") as file:
            json.dump({"hooks": {name: [{"hooks": [hook]}] for name in self.hooks}}, file)
        return path

    def write(self, name, text):
        with open(os.path.join(self.project, name), "w") as file:
            file.write(text)

    def read(self, name):
        with open(os.path.join(self.project, name)) as file:
            return file.read()

    def has(self, name):
        return os.path.exists(os.path.join(self.project, name))

    def keep(self, name, value):
        with open(os.path.join(self.config, name), "w") as file:
            json.dump(value, file)

    def transcripts(self):
        return {os.path.basename(path)[:-6]: rows_of(path) for path in glob.glob(self.config + "/projects/*/*.jsonl")}

    def mark(self):
        return len(self.vlad.events)

    def close(self):
        if self.terminal:
            self.terminal.close()
        self.vlad.close()
        self.api.close()
        if not os.environ.get("KEEP_TRIAL"):
            shutil.rmtree(self.folder, ignore_errors=True)


def refuse_what_others_own(folder):
    above = os.path.dirname(folder)
    while above != "/":
        if os.path.exists(os.path.join(above, ".claude")):
            os.rmdir(folder)
            raise SystemExit("%s holds a .claude the sessions would read: set TRIAL_FOLDER to a place outside it" % above)
        above = os.path.dirname(above)


def rows_of(path):
    with open(path) as file:
        return [json.loads(line) for line in file if line.strip()]
