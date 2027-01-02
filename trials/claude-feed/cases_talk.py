import difflib
import json
import struct
import time
import zlib

from case import Proof, ask, asked, case, decide, expect, finish, joined, ms, pieces, tool_end

MCP = json.dumps({"mcpServers": {"garden": {"command": "python3", "args": ["-I", "HERE/mcp_server.py"]}}})


def delays(rig, events):
    return [ms(event["received"], rig.api.moment_sent(event["text"])) for event in events if rig.api.moment_sent(event["text"])]


@case("Running text", "mod, turn.step")
def running_text(rig):
    since = ask(rig, "stream")
    finish(rig, since)
    heard = pieces(rig, "text", since)
    expect(joined(heard) == "".join("streamed-%02d " % n for n in range(30)), "text differs")
    expect(len(heard) >= 28, "only %d pieces" % len(heard))
    return Proof("%d pieces as they came, text complete" % len(heard), delays(rig, heard))


@case("Running thinking", "mod, turn.step")
def running_thinking(rig):
    since = ask(rig, "stream")
    finish(rig, since)
    heard = pieces(rig, "thinking", since)
    expect(joined(heard) == "Let me think slowly. ", "thinking differs")
    return Proof("%d pieces" % len(heard), delays(rig, heard))


@case("Tools: Read, Bash, Write, Edit, a failing one", "mod, tool.call", flags=["--allowedTools", "Bash,Edit,Write"])
def tools(rig):
    since = ask(rig, "tools")
    finish(rig, since)
    ends = rig.vlad.find("tool-end", since)
    kinds = [event["tool"] for event in ends]
    expect(sorted(kinds) == ["Bash", "Bash", "Edit", "Read", "Write"], kinds)
    edit = next(event for event in ends if event["tool"] == "Edit")
    expect(edit["result"]["structuredPatch"][0]["lines"] == [" one", "-two", "+2", " three"], edit["result"])
    failed = [event for event in ends if event["failed"]]
    expect(len(failed) == 1 and "3" in failed[0]["text"], "failure not told")
    written = joined(pieces(rig, "input", since))
    expect("echo hello from bash" in written, "input pieces missing")
    return Proof("5 calls with input, result, patch lines and the failure; input also while it is written", [ms(e["received"], e["at"] / 1000) for e in ends])


@case("Tools of an MCP server and skills", "mod, tool.call", flags=["--mcp-config", MCP])
def borrowed_tools(rig):
    since, request = asked(rig, "mcp")
    decide(rig, request, "allow")
    expect(tool_end(rig, since, "mcp__garden__water")["text"] == "watered roses", "no result")
    finish(rig, since)
    since = ask(rig, "skill")
    expect(tool_end(rig, since, "Skill")["result"]["commandName"] == "simplify", "no skill")
    return Proof("mcp__garden__water and Skill told like any other")


@case("A difference before permission, Edit", "mod, PermissionRequest")
def difference_before_edit(rig):
    since, request = asked(rig, "edit")
    before = rig.read("notes.txt")
    after = before.replace(request["input"]["old_string"], request["input"]["new_string"], 1)
    lines = [line for line in difflib.unified_diff(before.split("\n"), after.split("\n"), lineterm="", n=0)][3:]
    expect(lines == ["-two", "+zwei"] and before == "one\ntwo\nthree\n", lines)
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Edit")
    expect(rig.read("notes.txt") == after, "file not changed")
    return Proof("difference %s known while the file is untouched, then written" % lines, [ms(done["received"], at)])


@case("A difference before permission, new file", "mod, PermissionRequest")
def difference_before_write(rig):
    since, request = asked(rig, "write")
    expect(request["input"]["content"] == "fresh\n" and not rig.has("new.txt"), "file is there already")
    at = decide(rig, request, "allow")
    done = tool_end(rig, since, "Write")
    expect(rig.read("new.txt") == "fresh\n", "not written")
    return Proof("whole new content known before it exists", [ms(done["received"], at)])


@case("An error of the service", "mod, session.append and turn.complete")
def refused_by_service(rig):
    since = ask(rig, "refused")
    end = finish(rig, since)
    told = [row for row in rig.vlad.find("row", since) if "made-up refusal" in json.dumps(row["message"])]
    expect(told and end["reason"] != "answer", "error not told: %s" % end["reason"])
    return Proof("turn ends as %r, words of the service in the row" % end["reason"])


@case("Usage, context and cost", "mod, session.usage")
def usage(rig):
    since = ask(rig, "stream")
    finish(rig, since)
    told = rig.vlad.wait("usage", since=since)["usage"]
    expect(told["context"]["tokens"] == 1500 and told["cost"]["usd"] > 0, told)
    return Proof("context %(tokens)s of %(window)s" % told["context"] + ", cost, limits list")


@case("A mention of a file", "pasted, @path")
def mention(rig):
    since = rig.mark()
    rig.terminal.submit("look at @notes.txt please")
    finish(rig, since)
    expect(rig.api.heard_by_model("1\\tone\\n2\\ttwo") or rig.api.heard_by_model("one\\ntwo\\nthree"), "content did not reach the model")
    return Proof("the content of the file reached the model")


@case("A picture", "pasted path of a file")
def picture(rig):
    with open(rig.project + "/shot.png", "wb") as file:
        file.write(red_picture())
    since = rig.mark()
    at = time.time()
    rig.terminal.paste(rig.project + "/shot.png")
    rig.terminal.wait_for("[Image #1]")
    shown = time.time()
    rig.terminal.type(" what is this")
    time.sleep(0.2)
    rig.terminal.press("Enter")
    finish(rig, since)
    sent = [block for request in rig.api.requests for message in request["body"]["messages"]
            if isinstance(message["content"], list) for block in message["content"] if block["type"] == "image"]
    expect(sent, "no picture reached the model")
    return Proof("became [Image #1]; the model got %s" % sent[0]["source"]["media_type"], [ms(shown, at)])


def red_picture():
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    rows = b"".join(b"\x00" + b"\xff\x00\x00" * 8 for _ in range(8))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 8, 8, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))
