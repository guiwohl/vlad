import json
import re
from dataclasses import dataclass


@dataclass(frozen=True)
class Say:
    pieces: tuple
    pause: float


@dataclass(frozen=True)
class Call:
    name: str
    arguments: dict


def reply_to(request):
    items = [item for item in request.get("input", []) if item.get("role") != "developer"]
    if items and items[-1].get("type") in ("function_call_output", "custom_tool_call_output"):
        return Say(("tool finished",), 0.0)
    prompt = last_prompt(items)
    slow = re.match(r"slow (\d+) (\S+)", prompt)
    if slow:
        count, label = int(slow.group(1)), slow.group(2)
        return Say(tuple(f"{label}-{index} " for index in range(count)), 0.1)
    if prompt.startswith("escalate "):
        return Call("exec_command", _escalation(prompt.split()[1]))
    if prompt.startswith("ask "):
        return Call("request_user_input", _question(prompt.split()[1]))
    if prompt.startswith("patch "):
        return Call("exec_command", _patch(prompt.split()[1]))
    if prompt.startswith("serve "):
        seconds = prompt.split()[1]
        return Call("exec_command", {**_escalation(seconds), "cmd": f"sleep {seconds}", "yield_time_ms": 250})
    if prompt.startswith("plan "):
        return Say((f"<proposed_plan>\n# Plan {prompt.split()[1]}\n- step one\n</proposed_plan>\n",), 0.0)
    return Say((f"answer to {prompt}",), 0.0)


def last_prompt(items):
    for item in reversed(items):
        if item.get("type") == "message" and item.get("role") == "user":
            texts = [part.get("text", "") for part in item.get("content", [])]
            return texts[-1].strip() if texts else ""
    return ""


def _escalation(label):
    return {
        "cmd": f"touch ../escalated-{label}",
        "sandbox_permissions": "require_escalated",
        "justification": f"write {label} outside the workspace",
    }


def _patch(name):
    return {"cmd": f"apply_patch <<'EOF'\n*** Begin Patch\n*** Add File: {name}\n+first line\n+second line\n*** End Patch\nEOF\n"}


def _question(label):
    options = [{"label": "Yes", "description": "go"}, {"label": "No", "description": "stop"}]
    return {"questions": [{"id": label, "header": label, "question": f"Proceed with {label}?", "options": options}]}


def arguments_text(call):
    return json.dumps(call.arguments)
