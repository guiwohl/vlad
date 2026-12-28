# Agents

## Organisation

Spaces hold tabs; folders hold spaces and nest. A tab is one terminal. Spaces have a name, an icon, a
colour and a working directory. Everything can be reordered by dragging and by keyboard.
Closing the window ends nothing; closing a tab asks first when a program is still working.

## Status

| Status | Meaning | Shown as |
|---|---|---|
| Working | The agent is producing | moving mark and word |
| Waiting | It needs an answer or a permission | strongest mark, notification |
| Finished | Done, not yet seen | filled mark until the tab is viewed |
| Idle | Nothing happening | quiet |

Status is decided by the core from, in order: what the agent reports through its own hooks
(`vlad agent report`), terminal notifications and titles, then the foreground process and its output.
Colour never carries a status alone.

## What a terminal shows again

The core keeps one screen per terminal, so a client that arrives, or a core that restarts, shows the
same text, colours, modes, palette and pictures as before. Kitty pictures are sent again, the newest first
within 16 MiB. Not repeated: a picture placed at a cell that has scrolled away, the further frames of an
animation, Sixel pictures, and custom tab stops. A program started again in an ended tab begins on a blank
screen.

Programs learn that pictures are drawn from `CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1`, which Claude Code reads
because it knows only a few terminals by name. A value set by the person is left as it is.

A picture pasted into a terminal becomes a private file under `$XDG_RUNTIME_DIR/vlad/<instance>/pictures`
and its path is typed for the program. The latest 16 of each terminal are kept until its tab closes.

## Conversations

Each tab remembers the conversation of its agent, so two agents in one folder come back to their own
after a restart. The core chooses the identity of a Claude conversation when it starts it
(`--session-id`, then `--resume`). Codex tells its own through the hook
(`vlad agent report <state> codex`), and so does Claude when the person moves to another conversation.
Without an identity the latest conversation of the folder is continued; one that cannot be resumed is
replaced by a new one. A start command that already chooses a conversation is left as written.

## Around the terminals

- Meters at the top of the sidebar: processor, graphics, memory and temperature.
- Usage: what is left of the Claude and Codex limits, when each resets, and a dashboard with history.
- Open files at the bottom of the sidebar. A file opens in a popup over the agents; Escape minimises it.
- `vlad <path>` opens a file in the running window, or a folder in the editor.

## Default shortcuts

| Keys | Action |
|---|---|
| Ctrl+Q | Switch between Agents and Editor |
| Alt+1…9 | Go to a tab |
| Ctrl+Tab, Ctrl+Shift+Tab | Next, previous tab |
| Ctrl+Shift+T, Ctrl+Shift+W | New terminal, close terminal |
| Ctrl+E | Show the last file, minimise it again |
| Ctrl+Shift+E | Show or hide the sidebar |
| Ctrl+Shift+Plus, Ctrl+Shift+Minus | Terminal text size |

All other keys reach the program in the terminal.
