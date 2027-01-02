import unittest

from feed.frames import Opcode, decode, encode


class Frames(unittest.TestCase):
    def test_a_masked_text_frame_decodes_to_what_was_sent(self):
        wire = encode(Opcode.TEXT, b"hello", b"abcd")
        frame, rest = decode(wire)
        self.assertEqual((frame.opcode, frame.payload, rest), (Opcode.TEXT, b"hello", b""))

    def test_long_payloads_carry_their_length_in_extra_bytes(self):
        for size in (126, 70000):
            frame, rest = decode(encode(Opcode.TEXT, b"x" * size, b"abcd"))
            self.assertEqual((len(frame.payload), rest), (size, b""))

    def test_a_partial_frame_waits_for_the_rest(self):
        wire = encode(Opcode.TEXT, b"hello", b"abcd")
        self.assertEqual(decode(wire[:-1]), (None, wire[:-1]))


if __name__ == "__main__":
    unittest.main()
