import time
from dataclasses import dataclass, field

CASES = []


@dataclass
class Case:
    item: str
    route: str
    prove: object
    rig: dict = field(default_factory=dict)
    starts: bool = True
    kind: type = None


@dataclass
class Proof:
    told: str
    latencies: list = field(default_factory=list)


def case(item, route, starts=True, kind=None, **rig):
    def keep(prove):
        CASES.append(Case(item, route, prove, rig, starts, kind))
        return prove
    return keep


def expect(truth, what):
    if not truth:
        raise AssertionError(what)


def ms(later, earlier):
    return (later - earlier) * 1000


def sent(event):
    return event["at"] / 1000


def main_turn_ended(event):
    return not event.get("agent")


def finish(rig, since=0, timeout=20):
    return rig.vlad.wait("turn-end", since=since, timeout=timeout, where=main_turn_ended)


def ask(rig, scene):
    since = rig.mark()
    rig.terminal.submit("please scene:" + scene)
    return since


def asked(rig, scene):
    since = ask(rig, scene)
    request = rig.vlad.wait("request", since=since)
    rig.vlad.wait("state", since=since, status="waiting")
    return since, request


def decide(rig, request, behavior, remark=None, **more):
    at = time.time()
    if behavior == "allow":
        more.setdefault("updatedInput", request["input"])
    rig.vlad.answer(request, {"behavior": behavior, **more}, remark)
    return at


def tool_end(rig, since, tool):
    return rig.vlad.wait("tool-end", since=since, tool=tool)


def pieces(rig, part, since=0, **fields):
    return [event for event in rig.vlad.find("piece", since, part=part, **fields)]


def joined(events):
    return "".join(event["text"] for event in events)
