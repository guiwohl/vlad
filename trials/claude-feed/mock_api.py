import json
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class MockApi:
    def __init__(self, scenes):
        self.scenes = scenes
        self.sent = []
        self.requests = []
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), handler_for(self))
        self.server.daemon_threads = True
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    @property
    def address(self):
        return "http://127.0.0.1:%d" % self.server.server_address[1]

    def close(self):
        self.server.shutdown()

    def moment_sent(self, text):
        return next((at for at, piece in self.sent if text in piece), None)

    def heard_by_model(self, text):
        return any(text in json.dumps(request["body"]["messages"]) for request in self.requests)

    def steps_for(self, body):
        name, answered = scene_of(body["messages"])
        steps = self.scenes.get(name)
        if not body.get("tools") or steps is None:
            return [("text", ["All done."], 0)]
        if answered >= len(steps):
            return [("text", ["Finished %s." % name], 0)]
        return [with_plan_file(with_last_agent(step, body), body) for step in steps[answered]]


def with_plan_file(step, body):
    if step[0] != "tool" or step[2].get("file_path") != "PLANFILE":
        return step
    named = re.findall(r"/[^\s\"`\\]+/plans/[^\s\"`\\]+\.md", json.dumps(body))
    return (step[0], step[1], {**step[2], "file_path": named[-1]})


def with_last_agent(step, body):
    if step[0] != "tool" or step[2].get("to") != "LASTAGENT":
        return step
    named = re.findall(r"agentId: (\w+)", json.dumps(body))
    return (step[0], step[1], {**step[2], "to": named[-1]})


def texts_of(message):
    content = message["content"]
    if isinstance(content, str):
        return [content]
    return [block["text"] for block in content if block.get("type") == "text"]


def scene_of(messages):
    answered = 0
    for message in reversed(messages):
        if message["role"] == "assistant":
            answered += 1
            continue
        for text in reversed(texts_of(message)):
            if "scene:" in text:
                return text.rsplit("scene:", 1)[1].split()[0].strip(".,<>\"'"), answered
    return None, answered


def handler_for(mock):
    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, *_):
            pass

        def answer(self, value, status=200):
            data = json.dumps(value).encode()
            self.send_response(status)
            self.send_header("content-type", "application/json")
            self.send_header("content-length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            self.answer({"data": []})

        def do_HEAD(self):
            self.send_response(200)
            self.send_header("content-length", "0")
            self.end_headers()

        def do_POST(self):
            body = json.loads(self.rfile.read(int(self.headers.get("content-length", 0))) or b"{}")
            if "count_tokens" in self.path:
                return self.answer({"input_tokens": 10})
            if "/v1/messages" not in self.path:
                return self.answer({})
            mock.requests.append({"at": time.time(), "body": body})
            steps = mock.steps_for(body)
            if steps[0][0] == "error":
                return self.answer({"type": "error", "error": {"type": steps[0][2], "message": steps[0][3]}}, steps[0][1])
            if not body.get("stream"):
                return self.answer(message_of(body, [{"type": "text", "text": "All done."}]))
            self.stream(body, steps)

        def stream(self, body, steps):
            self.send_response(200)
            self.send_header("content-type", "text/event-stream")
            self.send_header("connection", "close")
            self.end_headers()
            self.close_connection = True
            try:
                self.tell("message_start", {"message": message_of(body, [])})
                for index, step in enumerate(steps):
                    self.block(index, step)
                stop = "tool_use" if any(step[0] == "tool" for step in steps) else "end_turn"
                self.tell("message_delta", {"delta": {"stop_reason": stop}, "usage": {"output_tokens": 20}})
                self.tell("message_stop", {})
            except (BrokenPipeError, ConnectionResetError):
                return

        def block(self, index, step):
            if step[0] == "tool":
                call = "toolu_%d_%d" % (time.time_ns(), index)
                self.open(index, {"type": "tool_use", "id": call, "name": step[1], "input": {}})
                written = json.dumps(step[2])
                for start in range(0, len(written), 40):
                    self.piece(index, {"type": "input_json_delta", "partial_json": written[start:start + 40]})
            elif step[0] == "thinking":
                self.open(index, {"type": "thinking", "thinking": "", "signature": ""})
                for text in step[1]:
                    self.piece(index, {"type": "thinking_delta", "thinking": text}, text)
                    time.sleep(step[2])
                self.piece(index, {"type": "signature_delta", "signature": "made-up"})
            else:
                self.open(index, {"type": "text", "text": ""})
                for text in step[1]:
                    self.piece(index, {"type": "text_delta", "text": text}, text)
                    time.sleep(step[2])
            self.tell("content_block_stop", {"index": index})

        def open(self, index, block):
            self.tell("content_block_start", {"index": index, "content_block": block})

        def piece(self, index, delta, text=None):
            if text:
                mock.sent.append((time.time(), text))
            self.tell("content_block_delta", {"index": index, "delta": delta})

        def tell(self, kind, data):
            self.wfile.write(("event: %s\ndata: %s\n\n" % (kind, json.dumps({"type": kind, **data}))).encode())
            self.wfile.flush()

    return Handler


def message_of(body, content):
    return {
        "id": "msg_%d" % time.time_ns(), "type": "message", "role": "assistant", "model": body.get("model"),
        "content": content, "stop_reason": "end_turn" if content else None, "stop_sequence": None,
        "usage": {"input_tokens": 1200, "output_tokens": 1, "cache_read_input_tokens": 300, "cache_creation_input_tokens": 0},
    }
