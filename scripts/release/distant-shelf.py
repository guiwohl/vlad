import http.server
import os
import pathlib
import sys
import time

shelf, version, told = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
PIECE = 250_000
PAUSES = {"releases": 0.05, "broken": 0.05, "slow": 0.5}


class DistantShelf(http.server.BaseHTTPRequestHandler):
    def log_message(self, *words):
        pass

    def do_GET(self):
        road, _, asked = self.path.lstrip("/").partition("/")
        if asked.startswith("latest/download/"):
            self.send_response(302)
            self.send_header("Location", f"/{road}/download/v{version}/{asked.rpartition('/')[2]}")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        place = shelf / pathlib.PurePosixPath(asked).name
        if road not in PAUSES or not place.is_file():
            return self.send_error(404)
        body = place.read_bytes()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            for at in range(0, len(body), PIECE):
                if road == "broken" and at > 1_000_000:
                    return
                self.wfile.write(body[at : at + PIECE])
                self.wfile.flush()
                time.sleep(PAUSES[road])
        except OSError:
            pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), DistantShelf)
with open(told + ".new", "w") as port:
    port.write(str(server.server_address[1]))
os.replace(told + ".new", told)
server.serve_forever()
