import os
import re
import struct
import time
import zlib

from case import Proof, expect, ms
from cases_core import asked, came, core_case, say, turn_over


def queue_of(rig):
    return re.findall(r"Queued \{ queued: QueuedId \{ number: (\d+) \}, words: (.*?), keeper: Keeper\.(\w+)", rig.talk("show"))


def png(path, shade):
    def part(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    rows = b"".join(b"\0" + bytes([shade, 80, 160]) * 32 for _ in range(32))
    data = b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", 32, 32, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows)) + part(b"IEND", b"")
    with open(path, "wb") as file:
        file.write(data)
    return data


def pictures_heard(rig):
    return max(sum(1 for message in request["body"]["messages"] if isinstance(message["content"], list)
                   for block in message["content"] if block.get("type") == "image") for request in rig.api.requests)


@core_case("Core: what waits at the agent")
def waits_at_the_agent(rig):
    since = say(rig, "stream")
    came(rig, since, "streamed-03")
    rig.talk("say", "one more")
    came(rig, since, "QueueChanged.*one more.*Keeper.Agent")
    number = queue_of(rig)[0][0]
    refused = rig.try_talk("take-back", number)
    expect(refused.returncode == 1, refused)
    came(rig, since, r"QueueChanged \{ queue: \[\]")
    return Proof("told as the agent's, and when it is taken; taking back: %s" % refused.stderr.strip())


@core_case("Core: what Vlad keeps for after this turn")
def waits_at_vlad(rig):
    since = say(rig, "stream")
    came(rig, since, "streamed-03")
    rig.talk("say", "first after", "--moment", "after")
    rig.talk("say", "second after", "--moment", "after")
    rig.talk("say", "third after", "--moment", "after")
    queue = queue_of(rig)
    expect([words for _, words, _ in queue] == ["first after", "second after", "third after"] and {keeper for _, _, keeper in queue} == {"Vlad"}, queue)
    rig.talk("take-back", queue[1][0])
    turn_over(rig, since)
    came(rig, since, "Content.Prompt.*first after")
    came(rig, since, "Content.Prompt.*third after")
    time.sleep(1)
    expect(not rig.api.heard_by_model("second after") and not queue_of(rig), queue_of(rig))
    return Proof("one by one after the turn, the one taken back never")


@core_case("Core: what Vlad keeps when the core is lost")
def kept_when_lost(rig):
    since = say(rig, "long")
    came(rig, since, "part-003")
    rig.talk("say", "kept words", "--moment", "after")
    time.sleep(0.5)
    rig.lose_the_core()
    time.sleep(0.5)
    rig.start_the_core()
    rig.follower = rig.live()
    expect([words for _, words, _ in queue_of(rig)] == ["kept words"], queue_of(rig))
    since = rig.follower.mark()
    rig.talk("stop")
    came(rig, since, "Content.Prompt.*kept words")
    return Proof("still waiting under the new core, and sent after the turn")


@core_case("Core: say in place of this turn")
def in_place(rig):
    since = say(rig, "long")
    came(rig, since, "part-003")
    rig.talk("say", "this instead", "--moment", "instead")
    came(rig, since, "TurnEnded.*Stopped")
    came(rig, since, "Content.Prompt.*this instead")
    return Proof("the turn is stopped and the words begin the next one")


@core_case("Core: pictures in a prompt")
def pictures(rig):
    first = png(rig.folder + "/one.png", 10)
    png(rig.folder + "/two.png", 200)
    since = rig.follower.mark()
    rig.talk("say", "what are these", "--picture", "%s/one.png,%s/two.png" % (rig.folder, rig.folder))
    turn_over(rig, since)
    expect(pictures_heard(rig) == 2 and rig.api.heard_by_model("what are these"), "the model saw %d" % pictures_heard(rig))
    shown = rig.talk("show")
    told = re.findall(r"PictureId \{ text: ([^ ]+) \}, format: ImageFormat.Png, byte_count: (\d+)", shown)
    expect(len(told) == 2 and int(told[0][1]) == len(first), told)
    read = rig.talk("picture", told[0][0])
    expect(", ".join(str(byte) for byte in first) in read, read[:200])
    with open(rig.folder + "/large.png", "wb") as file:
        file.write(b"x" * (5 * 1024 * 1024 + 1))
    refused = rig.try_talk("say", "too much", "--picture", rig.folder + "/large.png")
    expect(refused.returncode == 1, refused)
    return Proof("two reached the model and can be read back; 5 MiB and a byte: %s" % refused.stderr.strip())


def noise(path, side):
    def part(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    rows = b"".join(b"\0" + os.urandom(side * 3) for _ in range(side))
    data = b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", side, side, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 0)) + part(b"IEND", b"")
    with open(path, "wb") as file:
        file.write(data)
    return len(data)


@core_case("Core: a large picture in a prompt")
def large_picture(rig):
    size = noise(rig.folder + "/noise.png", 1250)
    since = rig.follower.mark()
    at = time.time()
    rig.talk("say", "look at it", "--picture", rig.folder + "/noise.png")
    taken = ms(time.time(), at)
    turn_over(rig, since)
    shown = rig.talk("show")
    told = re.search(r"PictureId \{ text: ([^ ]+) \}, format: ImageFormat.(\w+), byte_count: (\d+)", shown)
    expect(pictures_heard(rig) == 1 and told, shown[:600])
    expect(rig.talk("picture", told.group(1)).count(",") > int(told.group(3)) / 2, "not read back")
    return Proof("%d bytes sent; the agent made %s bytes %s of it, told and read back" % (size, told.group(3), told.group(2)), [taken])
