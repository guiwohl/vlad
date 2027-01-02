import time

from case import Proof, ask, asked, case, decide, expect, finish, joined, ms, pieces, tool_end

WHOLE = "".join("streamed-%02d " % n for n in range(30))


def same_numbers(rig, epoch):
    numbers = [event["sequence"] for event in rig.vlad.events if event["epoch"] == epoch]
    return numbers == list(range(1, len(numbers) + 1))


@case("Vlad is not there at the start", "mod keeps, then sends", starts=False)
def absent(rig):
    rig.vlad.close()
    rig.start(ready=False)
    rig.terminal.wait_for("? for shortcuts", 30)
    rig.terminal.submit("please scene:stream")
    rig.terminal.wait_for("streamed-29")
    at = time.time()
    rig.vlad.open()
    finish(rig)
    hello = rig.vlad.find("hello")
    expect(hello and joined(pieces(rig, "text")) == WHOLE and same_numbers(rig, hello[0]["epoch"]), "something is missing")
    return Proof("the terminal worked alone; all of it came when Vlad did", [ms(rig.vlad.find("turn-end")[0]["received"], at)])


@case("Connection lost in the middle of a stream", "mod sends again, Vlad drops repeats")
def lost_in_stream(rig):
    since = ask(rig, "stream")
    rig.vlad.wait("piece", since=since, part="text")
    rig.vlad.slowness = 0.3
    time.sleep(0.5)
    rig.vlad.close()
    rig.vlad.slowness = 0
    time.sleep(1)
    at = time.time()
    rig.vlad.open()
    first = rig.vlad.wait("piece", since=rig.mark(), part="text")
    finish(rig, since)
    epoch = rig.vlad.find("hello")[0]["epoch"]
    expect(joined(pieces(rig, "text", since)) == WHOLE and same_numbers(rig, epoch), "pieces lost or doubled")
    return Proof("text whole, numbers without a gap, %d repeated events dropped" % rig.vlad.repeated, [ms(first["received"], at)])


@case("Connection lost with a question open", "mod asks again for the answer")
def lost_in_question(rig):
    since, request = asked(rig, "bash")
    rig.vlad.close()
    time.sleep(1)
    expect("Do you want to proceed?" in rig.terminal.screen(), "the dialog went away")
    rig.vlad.open()
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Bash")
    return Proof("the dialog stayed; the answer after the return was taken", [ms(done["received"], at)])


@case("A slow Vlad", "mod never waits for it")
def slow(rig):
    def turn(slowness):
        rig.vlad.slowness = slowness
        since = ask(rig, "stream")
        end = finish(rig, since)
        begin = rig.vlad.find("turn-start", since)[0]
        return end["at"] - begin["at"]
    quick, held = turn(0), turn(1.0)
    expect(abs(held - quick) < 250, "turns of %d and %d ms" % (quick, held))
    return Proof("a turn took %d ms, and %d ms while each answer of Vlad took 1 s" % (quick, held))


@case("Too much waiting: told, then repaired", "mod, lost event, then session.messages", starts=False)
def overflow(rig):
    path = rig.mod + "/hooks/feed.js"
    with open(path) as file:
        text = file.read()
    with open(path, "w") as file:
        file.write(text.replace("const MOST_WAITING = 8 * 1024 * 1024", "const MOST_WAITING = 9000"))
    rig.start()
    time.sleep(0.5)
    rig.vlad.close()
    for turn in (1, 2):
        rig.terminal.submit("please scene:stream")
        rig.terminal.wait_until(lambda screen: screen.count("streamed-29") == turn, "the end of turn %d" % turn)
        time.sleep(0.5)
    rig.vlad.open()
    lost = rig.vlad.wait("lost")
    history = rig.vlad.carry_out("messages", query={})["answer"]
    expect(WHOLE.strip() in history[-1]["text"], history)
    return Proof("told that events %d to %d are gone; the whole conversation read again" % (lost["from"], lost["to"]))


@case("A view that opens in the middle of a stream", "events kept by Vlad")
def late_view(rig):
    since = ask(rig, "stream")
    rig.vlad.wait("piece", since=since, part="text", where=lambda event: "streamed-10" in event["text"])
    opened = rig.mark()
    before = joined(pieces(rig, "text", since)[: len([e for e in rig.vlad.events[since:opened] if e["kind"] == "piece" and e["part"] == "text"])])
    finish(rig, since)
    after = joined(pieces(rig, "text", opened))
    expect(before and after and before + after == WHOLE, (before, after))
    expect("streamed-29" in rig.terminal.screen(), "the terminal misses it")
    return Proof("%d letters kept, %d letters live, no seam; the terminal unchanged" % (len(before), len(after)))


@case("A view that opens with a question open", "events kept by Vlad")
def late_question(rig):
    since = asked(rig, "bash")[0]
    time.sleep(2)
    events = rig.vlad.events[since:]
    settled = {event["request"] for event in events if event["kind"] == "request-answered"}
    still = [event for event in events if event["kind"] == "request" and event["request"] not in settled]
    expect(len(still) == 1, still)
    at = decide(rig, still[0], "allow")
    return Proof("found open in the kept events and answered", [ms(tool_end(rig, since, "Bash")["received"], at)])


@case("A crash, then resume", "kill -9; --resume; session.messages")
def crash(rig):
    since = ask(rig, "tools")
    decide(rig, rig.vlad.wait("request", since=since), "allow")
    rig.vlad.wait("row", since=since, door="tool-result")
    session = rig.vlad.find("hello")[0]["session"]
    told = time.time()
    while not any("toolUseResult" in row for row in rig.transcripts()[session]):
        expect(time.time() < told + 5, "the transcript never got the result")
        time.sleep(0.01)
    written = ms(time.time(), told)
    rig.terminal.kill_program()
    time.sleep(0.5)
    since = rig.mark()
    at = time.time()
    rig.start("--resume", session)
    hello = rig.vlad.wait("hello", since=since)
    history = rig.vlad.carry_out("messages", query={"as": "api"})["answer"]
    kinds = [block["type"] for message in history for block in message["content"] if isinstance(block, dict)]
    expect(hello["session"] == session and "tool_use" in kinds and "tool_result" in kinds, (hello, kinds))
    return Proof("same session id, new epoch, same tab; %d messages back; the transcript had the result %d ms after the feed" % (len(history), written), [ms(hello["received"], at)])


@case("A process that ends without a word", "the PTY; the feed is only silent")
def silent_end(rig):
    since = ask(rig, "long")
    rig.vlad.wait("piece", since=since, part="text")
    rig.terminal.kill_program()
    time.sleep(1)
    expect(not rig.vlad.find("session-end", since) and not rig.terminal.alive(), "told after all")
    return Proof("no event tells it: Vlad must take the end from its PTY")
