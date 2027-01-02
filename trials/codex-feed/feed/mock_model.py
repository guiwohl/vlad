import itertools
import json
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from feed.replies import Call, arguments_text, reply_to

numbers = itertools.count(1)


class MockModel:
    def __init__(self):
        self.requests = []
        self.unknown_paths = []
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), _handler_for(self))
        self.server.daemon_threads = True
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    @property
    def url(self):
        return f"http://127.0.0.1:{self.server.server_address[1]}/v1"

    def close(self):
        self.server.shutdown()


def _handler_for(model):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *_):
            pass

        def do_GET(self):
            model.unknown_paths.append(self.path)
            self.send_response(404)
            self.end_headers()

        def do_POST(self):
            body = self.rfile.read(int(self.headers.get("content-length", 0)))
            if not self.path.endswith("/responses"):
                return self.do_GET()
            request = json.loads(body)
            model.requests.append(request)
            self.send_response(200)
            self.send_header("content-type", "text/event-stream")
            self.end_headers()
            try:
                _stream(self.wfile, reply_to(request))
            except (BrokenPipeError, ConnectionResetError):
                pass

    return Handler


def _stream(out, reply):
    number = next(numbers)
    response = f"resp_{number}"
    _send(out, "response.created", response={"id": response})
    if isinstance(reply, Call):
        item = {"type": "function_call", "id": f"fc_{number}", "call_id": f"call_{number}", "name": reply.name, "arguments": arguments_text(reply)}
        _send(out, "response.output_item.done", output_index=0, item=item)
    else:
        _say(out, f"msg_{number}", reply)
    usage = {"input_tokens": 10, "input_tokens_details": None, "output_tokens": 5, "output_tokens_details": None, "total_tokens": 15}
    _send(out, "response.completed", response={"id": response, "usage": usage})


def _say(out, item_id, reply):
    message = {"type": "message", "role": "assistant", "id": item_id}
    _send(out, "response.output_item.added", output_index=0, item={**message, "content": []})
    for piece in reply.pieces:
        time.sleep(reply.pause)
        _send(out, "response.output_text.delta", output_index=0, item_id=item_id, content_index=0, delta=piece)
    content = [{"type": "output_text", "text": "".join(reply.pieces)}]
    _send(out, "response.output_item.done", output_index=0, item={**message, "content": content})


def _send(out, kind, **fields):
    out.write(f"event: {kind}\ndata: {json.dumps({'type': kind, **fields})}\n\n".encode())
    out.flush()
