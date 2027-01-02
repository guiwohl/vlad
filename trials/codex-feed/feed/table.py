import sys
from dataclasses import dataclass

FAILED = "NOT SHOWN"


@dataclass(frozen=True)
class Row:
    item: str
    route: str
    result: str
    seconds: float = None

    def line(self):
        latency = "-" if self.seconds is None else f"{self.seconds * 1000:.0f} ms"
        return f"| {self.item} | {self.route} | {self.result} | {latency} |"


class Report:
    def __init__(self):
        self.rows = []

    def add(self, item, route, result, seconds=None):
        row = Row(item, route, " ".join(str(result).split()).replace("|", "/"), seconds)
        self.rows.append(row)
        print(row.line(), file=sys.stderr, flush=True)

    def attempt(self, item, route, observe):
        try:
            result, seconds = observe()
        except Exception as error:
            result, seconds = f"{FAILED}: {type(error).__name__}: {error}", None
        self.add(item, route, result, seconds)

    @property
    def complete(self):
        return not any(row.result.startswith(FAILED) for row in self.rows)

    def render(self):
        head = ["| item | route | result | latency |", "|---|---|---|---|"]
        return "\n".join([*head, *(row.line() for row in self.rows)])
