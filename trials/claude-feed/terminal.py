import os
import signal
import subprocess
import time


class Terminal:
    def __init__(self, folder, command, cwd, environment, columns=130, rows=45):
        self.socket = os.path.join(folder, "tmux.sock")
        words = ["env", "-i", *("%s=%s" % pair for pair in environment.items()), *command]
        self.tmux("new-session", "-d", "-s", "main", "-x", str(columns), "-y", str(rows), "-c", cwd, *words)
        self.server = int(self.tmux("display-message", "-p", "#{pid}").strip())
        self.program = int(self.tmux("display-message", "-p", "-t", "main", "#{pane_pid}").strip())

    def tmux(self, *words, given=None):
        done = subprocess.run(["tmux", "-S", self.socket, "-f", "/dev/null", *words], input=given, capture_output=True, text=True)
        return done.stdout

    def paste(self, text):
        self.tmux("load-buffer", "-", given=text)
        self.tmux("paste-buffer", "-p", "-d", "-t", "main")

    def submit(self, text):
        self.paste(text)
        time.sleep(0.15)
        self.press("Enter")

    def type(self, text):
        self.tmux("send-keys", "-t", "main", "-l", text)

    def press(self, *keys):
        self.tmux("send-keys", "-t", "main", *keys)

    def screen(self):
        return "\n".join(line.rstrip() for line in self.tmux("capture-pane", "-p", "-t", "main").split("\n"))

    def coloured(self):
        return self.tmux("capture-pane", "-p", "-e", "-t", "main")

    def wait_for(self, text, timeout=15):
        return self.wait_until(lambda screen: text in screen, "screen to show %r" % text, timeout)

    def wait_until(self, holds, what, timeout=15):
        end = time.time() + timeout
        while time.time() < end:
            screen = self.screen()
            if holds(screen):
                return screen
            time.sleep(0.05)
        raise AssertionError("waited %ss for %s\n%s" % (timeout, what, self.screen()))

    def alive(self):
        return os.path.exists("/proc/%d" % self.program)

    def kill_program(self):
        os.kill(self.program, signal.SIGKILL)

    def close(self):
        end(self.program)
        end(self.server)


def end(pid):
    try:
        os.kill(pid, signal.SIGTERM)
    except ProcessLookupError:
        return
    limit = time.time() + 5
    while time.time() < limit and os.path.exists("/proc/%d" % pid):
        time.sleep(0.05)
    if os.path.exists("/proc/%d" % pid):
        os.kill(pid, signal.SIGKILL)
