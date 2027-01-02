import os
import time
from contextlib import contextmanager
from pathlib import Path

from feed.app_server import Refused, Timeout
from feed.world import World

BASE = Path(os.environ.get("FEED_TRIAL_BASE", Path.home() / ".cache/vlad-trials/codex-feed"))
TITLE = 'tui.terminal_title=["thread-id","activity","project"]'


class Stage:
    def __init__(self, world, recordings):
        self.world = world
        self.recordings = recordings
        self.server = world.serve("a")
        self.terminal = self.open_terminal()
        self.vlad = world.client(self.server.socket)

    def open_terminal(self, *words):
        terminal = self.world.terminal(*words, "--remote", f"unix://{self.server.socket}", "-C", str(self.world.project), "-c", TITLE)
        terminal.wait_for("for shortcuts")
        time.sleep(0.5)
        return terminal

    def joined(self, prompt="hello"):
        self.terminal.submit(prompt)
        self.terminal.wait_for(f"answer to {prompt}")
        self.thread = self.shown_thread()
        self.join(self.thread)
        time.sleep(1)
        return self.thread

    def join(self, thread):
        return self.vlad.call("thread/resume", {"threadId": thread, "excludeTurns": True})

    def shown_thread(self, terminal=None, timeout=10):
        terminal = terminal or self.terminal
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            prefix = terminal.title().split("...")[0].split(" ")[0]
            found = [i for i in self.vlad.call("thread/loaded/list", {})["data"] if prefix and i.startswith(prefix)]
            if len(found) == 1:
                return found[0]
            time.sleep(0.1)
        raise Timeout(f"the title {terminal.title()!r} names no single loaded thread")

    def prompt(self, text):
        return self.vlad.call("turn/start", {"threadId": self.thread, "input": [{"type": "text", "text": text}]})["turn"]["id"]

    def completed(self, since, thread=None, timeout=20):
        return self.vlad.notified("turn/completed", since, timeout, threadId=thread or self.thread)

    def record(self, name):
        (self.recordings / f"{name}.ansi").write_text(self.terminal.colored())


@contextmanager
def stage(recordings, configuration=""):
    world = World(BASE)
    try:
        world.configure(configuration)
        yield Stage(world, recordings)
    finally:
        world.close()
        if not os.environ.get("FEED_TRIAL_KEEP"):
            world.remove()


def item_of(kind):
    def matches(message):
        return message.get("method") == "item/started" and message["params"]["item"]["type"] == kind

    return matches


def user_text(message):
    return " ".join(part.get("text", "") for part in message["params"]["item"]["content"])
