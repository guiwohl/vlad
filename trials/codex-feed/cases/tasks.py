import time

from feed.stage import after, item, stage

STARTED, FINISHED = "Code review started", "Code review finished"


def run(report):
    with stage() as s:
        s.joined()
        (s.world.project / "notes.txt").write_text("a change to review\n")
        report.attempt("review started by Vlad", "Vlad review/start", lambda: _review_vlad(s))
        report.attempt("review started in the terminal", "terminal /review", lambda: _review_terminal(s))
        report.attempt("compaction started by Vlad", "Vlad thread/compact/start", lambda: _compact_vlad(s))
        report.attempt("compaction started in the terminal", "terminal /compact", lambda: _compact_terminal(s))
        s.record("review")


def _review_vlad(s):
    since = s.vlad.mark()
    began = time.monotonic()
    s.vlad.call("review/start", {"threadId": s.thread, "target": {"type": "uncommittedChanges"}, "delivery": "inline"})
    shown = s.terminal.wait_for(STARTED)
    s.terminal.wait_for(FINISHED)
    s.completed(since)
    return "terminal draws start and end of the review", shown - began


def _review_terminal(s):
    since = s.vlad.mark()
    s.terminal.submit("/review")
    s.terminal.wait_for("Select a review preset")
    began = time.monotonic()
    s.terminal.press("Down", "Enter")
    entered = s.vlad.wait(item("enteredReviewMode"), since)
    s.vlad.wait(item("exitedReviewMode"), since)
    s.completed(since)
    return "Vlad gets enteredReviewMode and exitedReviewMode items", after(began, entered)


def _compact_vlad(s):
    since = s.vlad.mark()
    began = time.monotonic()
    s.vlad.call("thread/compact/start", {"threadId": s.thread})
    shown = s.terminal.wait_for("Context compacted")
    s.completed(since)
    return "terminal says Context compacted", shown - began


def _compact_terminal(s):
    since = s.vlad.mark()
    entered = s.terminal.submit("/compact")
    seen = s.vlad.wait(item("contextCompaction"), since)
    s.completed(since)
    return "Vlad gets a contextCompaction item", after(entered, seen)
