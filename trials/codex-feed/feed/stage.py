import os
import time
from contextlib import contextmanager
from pathlib import Path

from feed.app_server import Timeout
from feed.world import World

BASE = Path(os.environ.get("FEED_TRIAL_BASE", Path.home() / ".cache/vlad-trials/codex-feed"))
RECORDINGS = Path(__file__).resolve().parent.parent / "out"
TITLE = 'tui.terminal_title=["thread-id","activity","project"]'


class Stage:
    def __init__(self, world):
        self.world = world
        self.server = world.serve("a")
        self.terminal = self.open_terminal()
        self.vlad = world.client(self.server.socket)
        self.thread = None

    def open_terminal(self, *words, titled=True):
        address = ["--remote", f"unix://{self.server.socket}", "-C", str(self.world.project)]
        terminal = self.world.terminal(*words, *address, *(["-c", TITLE] if titled else []))
        terminal.wait_for("for shortcuts")
        time.sleep(0.5)
        return terminal

    def joined(self, prompt="hello"):
        self.terminal.submit(prompt)
        self.terminal.wait_for(f"answer to {prompt}")
        self.thread = self.shown_thread()
        self.join(self.thread)
        time.sleep(0.5)
        return self

    def join(self, thread, client=None):
        return (client or self.vlad).call("thread/resume", {"threadId": thread, "excludeTurns": True})

    def shown_thread(self, terminal=None, timeout=10):
        terminal = terminal or self.terminal
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            found = self.named_by(terminal.title())
            if len(found) == 1:
                return found[0]
            time.sleep(0.05)
        raise Timeout(f"the title {terminal.title()!r} names no single loaded thread")

    def named_by(self, title):
        prefix = title.split("...")[0].split(" ")[0]
        return [i for i in self.vlad.call("thread/loaded/list", {})["data"] if len(prefix) > 20 and i.startswith(prefix)]

    def prompt(self, text, thread=None):
        words = {"threadId": thread or self.thread, "input": [{"type": "text", "text": text}]}
        return self.vlad.call("turn/start", words)["turn"]["id"]

    def said(self, text, thread=None):
        since = self.vlad.mark()
        turn = self.prompt(text, thread)
        self.completed(since, thread)
        return turn

    def completed(self, since, thread=None, timeout=30):
        return self.vlad.notified("turn/completed", since, timeout, threadId=thread or self.thread)

    def started(self, since):
        return self.vlad.notified("turn/started", since, threadId=self.thread)["params"]["turn"]["id"]

    def model_saw(self, text):
        return any(text in str(request["input"]) for request in self.world.model.requests)

    def record(self, name, terminal=None):
        RECORDINGS.mkdir(exist_ok=True)
        (RECORDINGS / f"{name}.ansi").write_text((terminal or self.terminal).colored())


@contextmanager
def world(configuration=""):
    built = World(BASE)
    try:
        built.configure(configuration)
        yield built
    finally:
        built.close()
        if not os.environ.get("FEED_TRIAL_KEEP"):
            built.remove()


@contextmanager
def stage(configuration=""):
    with world(configuration) as built:
        yield Stage(built)


def item(kind, text=None):
    def matches(message):
        if message.get("method") != "item/started" or message["params"]["item"]["type"] != kind:
            return False
        return text is None or text in str(message["params"]["item"].get("content"))

    return matches


def method(name):
    return lambda message: message.get("method") == name


def after(started, message_or_time):
    return (message_or_time["at"] if isinstance(message_or_time, dict) else message_or_time) - started
