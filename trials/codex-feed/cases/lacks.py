import time

from feed.stage import after, method, stage

APPROVAL = "item/commandExecution/requestApproval"


def run(report):
    with stage() as s:
        s.joined()
        report.attempt("terminal quit while a permission is pending", "Vlad answers afterwards", lambda: _orphaned(s))
        s.terminal = s.open_terminal()
        report.attempt("remote mode: /daemon", "terminal screen", lambda: _daemon_menu(s))
        report.attempt("remote mode: a terminal started without -C in another folder", "cwd of the new thread", lambda: _folder(s))
        report.attempt("a terminal on the server and one without it resume one thread", "codex --no-daemon resume <id>", lambda: _locked(s))
        s.record("remote")


def _orphaned(s):
    since = s.vlad.mark()
    s.prompt("escalate orphan")
    request = s.vlad.wait(method(APPROVAL), since)
    s.terminal.wait_for("Would you like to run")
    s.terminal.end()
    time.sleep(2)
    began = time.monotonic()
    s.vlad.answer(request, {"decision": "accept"})
    done = s.completed(since)
    ran = (s.world.root / "escalated-orphan").exists()
    return f"the request stays open, command ran: {ran}, turn {done['params']['turn']['status']}", after(began, done)


def _daemon_menu(s):
    s.terminal.submit("/daemon")
    s.terminal.wait_for("Daemon")
    time.sleep(1)
    told = "Not connected to the local background server" in s.terminal.visible()
    s.terminal.press("Escape")
    return f"says it is not connected to the local background server: {told}", None


def _folder(s):
    other = s.world.root / "elsewhere"
    other.mkdir()
    since = s.vlad.mark()
    terminal = s.world.terminal("--remote", f"unix://{s.server.socket}", folder=other)
    terminal.wait_for("for shortcuts")
    started = s.vlad.wait(lambda m: m.get("method") == "thread/started" and not m["params"]["thread"]["ephemeral"], since)
    cwd = started["params"]["thread"]["cwd"]
    terminal.end()
    return "the server's folder, not the terminal's" if cwd == str(s.world.project) else f"{cwd.rsplit('/', 1)[-1]}", None


def _locked(s):
    terminal = s.world.terminal("--no-daemon", "resume", s.thread)
    time.sleep(5)
    screen = terminal.visible()
    s.record("second-writer", terminal)
    refusal = next((line.strip() for line in screen.splitlines() if "rror" in line or "lock" in line.lower() or "another" in line.lower()), None)
    terminal.end()
    return refusal or f"opens it; draws the earlier answer: {'answer to hello' in screen}", None
