def scenes_in(project):
    notes = project + "/notes.txt"
    words = ["word%02d " % number for number in range(40)]
    return {
        "stream": [[("thinking", ["Let me ", "think ", "slowly. "], 0.1), ("text", ["streamed-%02d " % n for n in range(30)], 0.1)]],
        "long": [[("text", ["part-%03d " % n for n in range(200)], 0.1)]],
        "tools": [
            [("text", ["I look first. "], 0), ("tool", "Read", {"file_path": notes}),
             ("tool", "Bash", {"command": "echo hello from bash", "description": "Say hello"})],
            [("tool", "Write", {"file_path": project + "/new.txt", "content": "fresh\n"})],
            [("tool", "Edit", {"file_path": notes, "old_string": "two", "new_string": "2"})],
            [("tool", "Bash", {"command": "exit 3", "description": "Fail on purpose"})],
            [("text", ["Tools are done."], 0)],
        ],
        "bash": [[("text", ["I make a file. "], 0), ("tool", "Bash", {"command": "touch made.txt", "description": "Make a file"})]],
        "wait": [[("tool", "Bash", {"command": "touch waited.txt; sleep 2", "description": "Wait a little"})]],
        "bash2": [[("tool", "Bash", {"command": "touch again.txt", "description": "Make another file"})]],
        "write": [[("tool", "Write", {"file_path": project + "/new.txt", "content": "fresh\n"})]],
        "two": [[("tool", "Bash", {"command": "touch a.txt", "description": "First"}),
                 ("tool", "Bash", {"command": "touch b.txt", "description": "Second"})]],
        "mcp": [[("tool", "mcp__garden__water", {"bed": "roses"})]],
        "skill": [[("tool", "Skill", {"skill": "simplify"})]],
        "edit": [[("tool", "Read", {"file_path": notes})], [("tool", "Edit", {"file_path": notes, "old_string": "two", "new_string": "zwei"})]],
        "ask": [[("tool", "AskUserQuestion", {"questions": [
            {"question": "Which colour?", "header": "Colour", "multiSelect": False, "options": [
                {"label": "Red", "description": "Warm"}, {"label": "Blue", "description": "Cold"}]},
            {"question": "Which fruit?", "header": "Fruit", "multiSelect": True, "options": [
                {"label": "Apple", "description": "Crisp"}, {"label": "Pear", "description": "Soft"}]},
        ]})]],
        "plan": [[("text", ["Here is a plan. "], 0), ("tool", "Write", {"file_path": "PLANFILE", "content": "# Plan\n1. Dig\n"})],
                 [("tool", "ExitPlanMode", {})]],
        "plan-now": [[("tool", "ExitPlanMode", {})]],
        "agent": [[("tool", "Agent", {"description": "Look around", "prompt": "scene:child", "subagent_type": "general-purpose"})]],
        "agent-behind": [[("tool", "Agent", {"description": "Look behind", "prompt": "scene:child", "subagent_type": "general-purpose", "run_in_background": True})]],
        "agent-again": [[("tool", "SendMessage", {"to": "LASTAGENT", "summary": "Look once more", "message": "scene:child"})]],
        "agent-asks": [[("tool", "Agent", {"description": "Look around", "prompt": "scene:child-asks", "subagent_type": "general-purpose"})]],
        "child-asks": [[("tool", "Bash", {"command": "touch child.txt", "description": "Child makes a file"})]],
        "child": [[("text", words[:12], 0.1), ("tool", "Bash", {"command": "echo from the child", "description": "Child says hello"})],
                  [("text", ["The child is done."], 0)]],
        "behind": [[("tool", "Bash", {"command": "sleep 3; echo behind", "description": "Wait behind", "run_in_background": True})]],
        "slow-tool": [[("tool", "Bash", {"command": "for i in 1 2 3 4 5 6; do echo tick-$i; sleep 1; done", "description": "Tick"})],
                      [("text", ["Ticked."], 0)]],
        "tasks": [[("tool", "TaskCreate", {"subject": "Dig the bed", "description": "Dig it deep"})],
                  [("tool", "TaskUpdate", {"taskId": "1", "status": "in_progress"})],
                  [("tool", "TaskUpdate", {"taskId": "1", "status": "completed"})]],
        "refused": [[("error", 400, "invalid_request_error", "made-up refusal")]],
    }
