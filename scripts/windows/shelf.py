import http.server
import pathlib
import re
import sys


class Shelf(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        asked = re.fullmatch(r"bytes=(\d+)-(\d+)", self.headers.get("Range", ""))
        place = pathlib.Path(self.translate_path(self.path))
        if not asked or not place.is_file():
            return super().do_GET()
        first, last = map(int, asked.groups())
        whole = place.read_bytes()
        piece = whole[first : last + 1]
        self.send_response(206)
        self.send_header("Content-Range", f"bytes {first}-{first + len(piece) - 1}/{len(whole)}")
        self.send_header("Content-Length", str(len(piece)))
        self.end_headers()
        self.wfile.write(piece)

    def log_message(self, *words):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), lambda *given: Shelf(*given, directory=sys.argv[2])).serve_forever()
