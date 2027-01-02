import os
import subprocess
import sys
import tempfile
import time
import traceback
from concurrent.futures import ThreadPoolExecutor
from statistics import median

import cases_asking
import cases_core
import cases_core_cost
import cases_core_helpers
import cases_core_more
import cases_core_past
import cases_core_person
import cases_core_queue
import cases_core_reopen
import cases_core_shell
import cases_person
import cases_session
import cases_talk
import cases_wire
import cases_work
from case import CASES
from rig import CLAUDE, Rig

MANUAL = ["--permission-mode", "manual"]
AT_ONCE = int(os.environ.get("TRIAL_AT_ONCE", "4"))


def prove(case):
    given = dict(case.rig)
    flags = given.pop("flags", [])
    make = case.kind or Rig
    rig = make(flags=flags if "--permission-mode" in flags else MANUAL + flags, **given)
    try:
        if case.starts:
            rig.start()
        return case, case.prove(rig), None
    except Exception:
        screen = rig.terminal.screen() if getattr(rig, "terminal", None) else ""
        return case, None, traceback.format_exc() + "\n" + "\n".join(line for line in screen.split("\n") if line.strip())
    finally:
        rig.close()


def pace(latencies):
    if not latencies:
        return ""
    if len(latencies) == 1:
        return "%d ms" % latencies[0]
    return "%d ms median, %d worst of %d" % (median(latencies), max(latencies), len(latencies))


def main():
    wanted = [word.lower() for word in sys.argv[1:]]
    chosen = [case for case in CASES if not wanted or any(word in case.item.lower() for word in wanted)]
    if not chosen:
        sys.exit("no case holds %s" % wanted)
    version = subprocess.run([CLAUDE, "--version"], capture_output=True, text=True, env={"HOME": tempfile.gettempdir(), "PATH": "/usr/bin"}).stdout.strip()
    begun = time.time()
    with ThreadPoolExecutor(AT_ONCE) as pool:
        results = list(pool.map(prove, chosen))
    print("| Item | Route | Result | Latency |\n|---|---|---|---|")
    for case, proof, trouble in results:
        told = proof.told if proof else "FAILED"
        print("| %s | %s | %s | %s |" % (case.item, case.route, told, pace(proof.latencies) if proof else ""))
    failed = [(case, trouble) for case, _, trouble in results if trouble]
    print("\n%d of %d proven with %s in %d s" % (len(results) - len(failed), len(results), version, time.time() - begun))
    for case, trouble in failed:
        print("\n--- %s\n%s" % (case.item, trouble))
    sys.exit(1 if failed else 0)


main()
