import os
import re
import shutil
import signal
import struct
import subprocess
import time
import zlib

from cases.screen import PATIENCE, Screen, _made, _timed
from cases.vlad import CODEX, VLAD, Vlad
from feed.stage import world

WORK = re.compile(r"works: \[Work \{ work: WorkId \{ text: (\w+)")


class Installed(Vlad):
    def __init__(self, w):
        super().__init__(w, CODEX)
        self.program = w.root / "installed"
        shutil.copy2(VLAD, self.program)

    def __call__(self, *words):
        done = subprocess.run([self.program, *words], env=self.environment, cwd=self.world.project, capture_output=True, text=True, timeout=30)
        if done.returncode:
            raise RuntimeError(f"vlad {' '.join(words)}: {done.stderr.strip()}")
        return done.stdout

    def replace(self):
        beside = self.program.with_suffix(".new")
        shutil.copy(VLAD, beside)
        os.replace(beside, self.program)


def run(report):
    if not VLAD.exists():
        report.add("Codex on the screen of Vlad, the rest", "build/vlad", "NOT SHOWN: build/vlad is missing")
        return
    with world() as w:
        vlad = Installed(w)
        vlad("config", "set", "agents.screen", "true")
        try:
            vlad("space", "add", "trial", str(w.project))
            screen = Screen(vlad, vlad.open())
            screen("say", "hello")
            screen.shows("answer to hello", "TurnEnded")
            for name, step in STEPS:
                report.attempt(f"screen: {name}", "through the core", lambda: _timed(step, w, vlad, screen))
        finally:
            vlad("core", "stop", "--stop-working-agents")


def _until(truth):
    deadline = time.monotonic() + PATIENCE
    while not truth():
        if time.monotonic() > deadline:
            return False
        time.sleep(0.1)
    return True


def _codex_words(w):
    return [[word.decode(errors="replace") for word in words] for _, words, _ in w.processes() if b"--remote" in words or b"--no-daemon" in words or b"app-server" in words]


def _model(w, vlad, screen):
    choices = screen("choices")
    offered = "gpt-5.5" in choices and "low" in choices
    screen("model", "gpt-5.5")
    screen.shows("name: gpt-5.5")
    screen("effort", "low")
    screen.shows("value: low")
    screen("say", "after the change")
    screen.shows("answer to after the change")
    asked = w.model.requests[-1]
    return f"choices listed: {offered}; the model was then asked for {asked['model']} with effort {asked['reasoning']['effort']}"


def _compaction(w, vlad, screen):
    screen("compact")
    screen.shows("Content.Compacted", gone=("Activity.Compacting",))
    return "the compaction is shown and ends"


def _background(w, vlad, screen):
    screen("say", "serve 60")
    screen.shows("Permission")
    screen("allow")
    seen = screen.shows("works: [Work", "tool finished")
    work = WORK.search(seen).group(1)
    screen("stop-work", work)
    screen.shows("works: []")
    return "a command that outlived its turn is shown as work and stopped from the screen"


def _picture(w, vlad, screen):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    picture = w.project / "red.png"
    pixels = zlib.compress((b"\0" + b"\xff\0\0" * 8) * 8)
    picture.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 8, 8, 8, 2, 0, 0, 0)) + chunk(b"IDAT", pixels) + chunk(b"IEND", b""))
    screen("say", "look here", "--picture", str(picture))
    screen.shows("answer to", "look here")
    seen = _until(lambda: "input_image" in str(w.model.requests[-1]["input"]))
    return f"the model received the picture: {seen}"


def _queue(w, vlad, screen):
    screen("say", "slow 40 busy")
    screen.shows("busy-3 ")
    screen("say", "queued words", "--moment", "after")
    held = "queued words" in screen.shows("queue: [Queued")
    screen.shows("answer to queued words", "busy-39", "queue: []")
    return f"kept while the turn ran: {held}; said and answered after it"


def _resume(w, vlad, screen):
    for pid, _, _ in list(w.processes()):
        os.kill(pid, signal.SIGKILL)
    time.sleep(1)
    vlad("core", "start")
    screen.shows("feed: Feed.Live", "answer to queued words")
    words = [found for found in _codex_words(w) if "resume" in found and "--remote" in found]
    screen("say", "after the resume")
    screen.shows("answer to after the resume")
    return f"after holder, core and Codex were killed: started as codex resume <id> --remote: {bool(words)}; history shown; a new prompt is answered"


def _renewed(w, vlad):
    cores = [pid for pid, words, _ in w.processes() if words[0] == str(vlad.program).encode()]
    vlad.replace()
    new = vlad.program.stat().st_ino
    renewed = _until(lambda: any(_runs(pid) == new for pid in cores))
    time.sleep(2)
    return renewed


def _renewal_at_rest(w, vlad, screen):
    renewed = _renewed(w, vlad)
    screen.shows("feed: Feed.Live", "answer to after the resume")
    screen("say", "after the renewal")
    screen.shows("answer to after the renewal")
    return f"core renewed in place: {renewed}; the same server is reached again, history shown, a new prompt is answered"


def _renewal(w, vlad, screen):
    screen("say", "escalate three")
    screen.shows("Permission", "touch ../escalated-three")
    renewed = _renewed(w, vlad)
    screen.shows("feed: Feed.Live", "askings: [Asking", "touch ../escalated-three")
    screen("allow")
    screen.shows("tool finished", gone=("askings: [Asking",))
    return f"core renewed in place: {renewed}; the pending permission is shown again and allowed, file made: {_made(w.root / 'escalated-three')}"


def _runs(pid):
    try:
        return os.stat(f"/proc/{pid}/exe").st_ino
    except OSError:
        return None


def _off(w, vlad, screen):
    vlad("config", "set", "agents.screen", "false")
    plain = Screen(vlad, vlad.open())
    seen = plain.shows("SettingIsOff")
    vlad("tab", "send", plain.tab, "typed with the screen off")
    answered = _until(lambda: any("typed with the screen off" in str(request["input"]) for request in w.model.requests))
    alone = [found for found in _codex_words(w) if "--no-daemon" in found]
    its_server = [found for found in _codex_words(w) if any(f"codex-{plain.tab}.sock" in word for word in found)]
    return f"not offered, setting off; started with --no-daemon: {bool(alone)}; a server of its own: {bool(its_server)}; a typed prompt reaches the model: {answered}"


STEPS = (
    ("model and effort", _model),
    ("compaction", _compaction),
    ("background work", _background),
    ("a picture", _picture),
    ("queue", _queue),
    ("resume over --remote", _resume),
    ("core renewed at rest", _renewal_at_rest),
    ("core renewed with a request pending", _renewal),
    ("setting off", _off),
)
