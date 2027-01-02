import enum
import struct
from dataclasses import dataclass


class Opcode(enum.IntEnum):
    CONTINUATION = 0
    TEXT = 1
    BINARY = 2
    CLOSE = 8
    PING = 9
    PONG = 10


@dataclass(frozen=True)
class Frame:
    opcode: Opcode
    payload: bytes
    final: bool


def encode(opcode, payload, mask):
    size = len(payload)
    head = bytes([0x80 | opcode])
    if size < 126:
        head += bytes([0x80 | size])
    elif size < 65536:
        head += bytes([0x80 | 126]) + struct.pack(">H", size)
    else:
        head += bytes([0x80 | 127]) + struct.pack(">Q", size)
    return head + mask + _masked(payload, mask)


def decode(buffer):
    if len(buffer) < 2:
        return None, buffer
    final, opcode = bool(buffer[0] & 0x80), Opcode(buffer[0] & 0x0F)
    masked, size, start = bool(buffer[1] & 0x80), buffer[1] & 0x7F, 2
    extra = {126: 2, 127: 8}.get(size, 0)
    if extra:
        if len(buffer) < start + extra:
            return None, buffer
        size, start = int.from_bytes(buffer[start : start + extra], "big"), start + extra
    mask = buffer[start : start + 4] if masked else b""
    start += len(mask)
    if len(buffer) < start + size:
        return None, buffer
    payload = buffer[start : start + size]
    return Frame(opcode, _masked(payload, mask) if masked else bytes(payload), final), buffer[start + size :]


def _masked(payload, mask):
    size = len(payload)
    key = int.from_bytes((mask * (size // 4 + 1))[:size], "big")
    return (int.from_bytes(payload, "big") ^ key).to_bytes(size, "big")
