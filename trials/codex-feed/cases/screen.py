import time

from cases.vlad import CODEX, VLAD, Vlad
from feed.stage import RECORDINGS, world

PATIENCE = 20


class Screen:
    def __init__(self, vlad, tab):
        self.vlad, self.tab = vlad, str(tab)

    def __call__(self, action, *words):
        if action == "say" and "--moment" not in words:
            self.shows("activity: Activity.Idle")
        return self.vlad("conversation", action, self.tab, *words)

    def shows(self, *words, gone=()):
        deadline = time.monotonic() + PATIENCE
        while True:
            seen = self("show")
            if all(word in seen for word in words) and not any(word in seen for word in gone):
                return seen
            if time.monotonic() > deadline:
                RECORDINGS.mkdir(exist_ok=True)
                (RECORDINGS / "screen-missed.txt").write_text(seen)
                raise RuntimeError(f"the screen never showed {words} without {gone}")
            time.sleep(0.1)


def run(report):
    if not VLAD.exists():
        report.add("Codex on the screen of Vlad", "build/vlad", "NOT SHOWN: build/vlad is missing")
        return
    with world() as w:
        vlad = Vlad(w, CODEX)
        vlad("config", "set", "agents.screen", "true")
        try:
            vlad("space", "add", "trial", str(w.project))
            screen = Screen(vlad, vlad.open())
            for name, step in STEPS:
                report.attempt(f"screen: {name}", "through the core", lambda: _timed(step, w, vlad, screen))
        finally:
            vlad("core", "stop", "--stop-working-agents")


def _timed(step, w, vlad, screen):
    began = time.monotonic()
    return step(w, vlad, screen), time.monotonic() - began


def _made(path):
    deadline = time.monotonic() + PATIENCE
    while not path.exists() and time.monotonic() < deadline:
        time.sleep(0.05)
    return path.exists()


def _live(w, vlad, screen):
    screen.shows("feed: Feed.Live", "Codex")
    return "the feed is live before the first prompt"


def _say(w, vlad, screen):
    screen("say", "hello")
    screen.shows("answer to hello", "TurnEnded")
    return "the prompt and the answer are shown"


def _growing(w, vlad, screen):
    screen("say", "slow 100 word")
    screen.shows("word-3 ", gone=("word-99",))
    screen("stop")
    screen.shows("Stopped", gone=("word-99",))
    return "the text grows and a stop ends the turn"


def _typed(w, vlad, screen):
    vlad("tab", "send", screen.tab, "typed in the terminal")
    screen.shows("answer to typed in the terminal")
    return "a prompt typed in the terminal is shown"


def _command(w, vlad, screen):
    screen("say", "escalate one")
    screen.shows("Permission", "touch ../escalated-one")
    waiting = vlad.tabs()[-1]["status"]
    screen("allow")
    screen.shows("tool finished", gone=("Permission",))
    return f"asked while the tab was {waiting}, allowed, file made: {_made(w.root / 'escalated-one')}"


def _change(w, vlad, screen):
    screen("say", "patch ../outside.txt")
    screen.shows("Permission", "first line", "outside.txt")
    screen("allow")
    screen.shows("tool finished", gone=("Permission",))
    return f"shown with its difference, allowed, file made: {_made(w.root / 'outside.txt')}"


def _question(w, vlad, screen):
    screen("mode", "plan")
    screen.shows("Planning")
    screen("say", "ask first")
    screen.shows("Proceed with first?")
    screen("reply", "0")
    screen.shows("tool finished", gone=("askings: [Asking",))
    screen("mode", "ask")
    screen.shows("AskEach")
    return "plan mode set, question answered, mode set back"


def _closed(w, vlad, screen):
    def servers():
        return [pid for pid, words, _ in w.processes() if b"app-server" in words and any(b"codex-" in word for word in words)]

    before = len(servers())
    vlad("tab", "close", screen.tab)
    deadline = time.monotonic() + PATIENCE
    while servers() and time.monotonic() < deadline:
        time.sleep(0.1)
    return f"server processes of the tab before: {before > 0}, after closing it: {len(servers())}"


STEPS = (
    ("live", _live),
    ("say", _say),
    ("growing text and stop", _growing),
    ("typed in the terminal", _typed),
    ("a command asking permission", _command),
    ("a change asking permission", _change),
    ("mode and question", _question),
    ("the tab closed", _closed),
)
