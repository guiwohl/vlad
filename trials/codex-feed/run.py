#!/usr/bin/env python3
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from feed import sandbox
from feed.stage import RECORDINGS
from feed.table import Report

CASES = ["join", "events", "turns", "requests", "modes", "tasks", "rewind", "threads", "lifecycle", "lacks", "daemon", "vlad", "screen", "screen_more"]
REPOSITORY = HERE.parents[1]


def build_vlad():
    if os.environ.get(sandbox.MARKER) or (REPOSITORY / "build/vlad").exists():
        return
    path = f"{Path.home() / '.blood/bin'}:{os.environ['PATH']}"
    subprocess.run(["blood", "build", "cli.main", "-o", "build/vlad"], cwd=REPOSITORY, env={**os.environ, "PATH": path}, check=True)


def main(chosen):
    build_vlad()
    sandbox.enter()
    report = Report()
    for name in chosen or CASES:
        case = __import__(f"cases.{name}", fromlist=["run"])
        report.attempt(f"case {name} runs to its end", "harness", lambda: _ran(case, report))
    report.rows = [row for row in report.rows if row.result != "ran"]
    RECORDINGS.mkdir(exist_ok=True)
    (RECORDINGS / "table.md").write_text(report.render() + "\n")
    print(report.render())
    return 0 if report.complete else 1


def _ran(case, report):
    case.run(report)
    return "ran", None


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
