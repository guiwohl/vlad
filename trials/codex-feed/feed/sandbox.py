import os
import shutil
import subprocess
import sys

MARKER = "FEED_TRIAL_INSIDE"


def enter():
    if os.environ.get(MARKER):
        subprocess.run(["ip", "link", "set", "lo", "up"], check=True)
        return
    unshare = shutil.which("unshare")
    if not unshare:
        sys.exit("unshare is needed: the trial must not be able to reach any network")
    words = [unshare, "--user", "--map-current-user", "--keep-caps", "--net", "--pid", "--fork", "--mount-proc", "--kill-child"]
    sys.exit(subprocess.run([*words, sys.executable, *sys.argv], env={**os.environ, MARKER: "1"}).returncode)
