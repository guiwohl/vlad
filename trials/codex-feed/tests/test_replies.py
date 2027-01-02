import unittest

from feed.replies import Call, Say, reply_to


def request(*items):
    return {"input": list(items)}


def asked(text):
    return {"type": "message", "role": "user", "content": [{"type": "input_text", "text": text}]}


class Replies(unittest.TestCase):
    def test_a_plain_prompt_is_answered_with_its_own_words(self):
        self.assertEqual(reply_to(request(asked("hello"))), Say(("answer to hello",), 0.0))

    def test_a_slow_prompt_is_streamed_in_pieces(self):
        reply = reply_to(request(asked("slow 3 one")))
        self.assertEqual((len(reply.pieces), reply.pause > 0), (3, True))

    def test_an_escalating_prompt_calls_the_shell_outside_the_sandbox(self):
        reply = reply_to(request(asked("escalate alpha")))
        self.assertIsInstance(reply, Call)
        self.assertEqual(reply.arguments["sandbox_permissions"], "require_escalated")

    def test_the_output_of_a_tool_ends_the_turn(self):
        output = {"type": "function_call_output", "call_id": "c", "output": "x"}
        self.assertEqual(reply_to(request(asked("escalate alpha"), output)), Say(("tool finished",), 0.0))


if __name__ == "__main__":
    unittest.main()
