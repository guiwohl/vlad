# Agents

## Organisation

Spaces hold tabs; folders hold spaces and nest. A tab is one terminal. Spaces have a name and a
working directory, and their name decides their avatar. A new space asks for its name only and has the home of the person as its
directory. A new tab starts in the directory of the tab of that space the person is looking at; if none is on the screen, in the
one of the newest tab of the space; if the space has no tab, in its own directory. A directory that is gone gives way to the home. Folders have a name, an icon and a colour. Everything can be reordered by dragging and by keyboard.
Closing the window ends nothing; closing a tab asks first when a program is still working.

## Status

| Status | Meaning | Shown as |
|---|---|---|
| Working | The agent is producing | moving mark in quiet ink and word; only now the icon of the agent has its colour |
| Waiting | It needs an answer or a permission | dot inside a thin ring, the only amber in the tree; the ring opens three times when the wait begins, then rests; notification |
| Finished | Done, not yet seen | plain dot until the tab is viewed |
| Idle | Nothing happening | quiet |

Status is decided by the core from, in order: what the agent reports through its own hooks
(`vlad agent report`), terminal notifications and titles, then the foreground process and its output.
Colour never carries a status alone.

### When a question is answered

No agent has a hook for "the person has answered", so the core decides it from what it sees. A wait told by a
hook ends in one of these ways:

| What happens | Status |
|---|---|
| The agent reports again, or leaves | What it reports |
| An answer is typed, and the title turns from its mark of rest to its mark of work | Working, at once |
| An answer is typed, and the program then prints for 1.5 s without a pause of 1.2 s | Working |
| Escape or Ctrl+C is typed, and the program then prints nothing for 1.2 s | Finished |

An answer is Enter, a digit from 1 to 9, Escape or Ctrl+C, and in Codex also `y`, `a` and `p`. Other typing, arrows,
pastes, redraws and echoes answer nothing. The 1.5 s count from the last key. What is printed counts only if the
program had been quiet for 1.2 s before the answer: a program that turns a spinner while it asks proves nothing by turning
it. An answer followed by a pause is forgotten, because the next question of the same dialog looks just like that. A new
question starts from nothing.

A late "not waiting" is preferred to a false one. So these stay waiting until the next report of the agent:

- an answer given within 1.2 s of the question, unless the title tells it;
- "No" chosen from the list with Enter or a digit, when the turn ends there: it cannot be told from a second question;
- an answer given outside the terminal, as from a phone.

Escape or Ctrl+C typed while an agent works ends its turn by the same rule, because an interrupted turn reports nothing.
Claude Code from 2.1.335 has an `Interrupt` hook; it is not installed, because older versions greet it with a warning.

A report of work ends a wait even when it comes from another tool or helper of the same agent that runs beside the
question; the notification of Claude brings the wait back about six seconds after the last key.

A notification of any other program (OSC 9, 777 or 99) marks its tab as finished until the tab is viewed. Its
words, cut to one line, reach the desktop while the window is not in front, unless `terminal.notifications` is
off; the terminal interface tells them in its message line. A client older than contract 2.2 shows the mark once
it connects again.

## What a terminal shows again

The core keeps one screen per terminal, so a client that arrives, or a core that restarts, shows the
same text, colours, modes, palette and pictures as before. Kitty pictures are sent again, the newest first
within 16 MiB. Of a picture placed at a cell, only the part still on the screen is repeated. Not repeated:
the further frames of an animation, Sixel pictures, and custom tab stops. A program started again in an ended tab begins on a blank
screen.

Programs learn that pictures are drawn from `CLAUDE_CODE_FORCE_TERMINAL_IMAGES=1`, which Claude Code reads
because it knows only a few terminals by name. A value set by the person is left as it is. The terminal
interface passes pictures on to an outer terminal that can draw them, and shows `[picture]` in any other.

A picture named by file, temporary file or shared memory is read by the core, at most 11 MiB, and travels
to clients as bytes. While it is read, what the program wrote after it waits. Only regular files are read,
never through a link at the end of the path, never under `/dev`, `/proc` or `/sys`. A temporary file is
removed only if it lies in a folder for temporary files and bears the mark the Kitty protocol asks for.
Output a restarted core reads again never makes it read a file.

## Questions a program asks its terminal

Only the core answers, so an answer comes once however many clients watch, and in the order asked. Clients
drop the answers of their own emulator. A window tells the core how it looks (`ShowTerminalsAs`: cell size
in pixels, colours, light or dark) before it watches a terminal and whenever that changes. A terminal has
the look of the client whose size it has, or else the latest look told; its program learns the size in
pixels from the terminal device as well.

A picture pasted into a terminal becomes a private file under `$XDG_RUNTIME_DIR/vlad/<instance>/pictures`
and its path is typed for the program. The latest 16 of each terminal are kept until its tab closes.

## Conversations

Each tab remembers the conversation of its agent, so two agents in one folder come back to their own
after a restart. The core chooses the identity of a Claude conversation when it starts it
(`--session-id`, then `--resume`). Codex tells its own through the hook
(`vlad agent report <state> codex`), and so does Claude when the person moves to another conversation.
Without an identity the latest conversation of the folder is continued; one that cannot be resumed is
replaced by a new one. A start command that already chooses a conversation is left as written.

A Claude that is given the [agent screen](15-agent-screen.md) also tells its state through it. What it says there comes
before the rules above, which go on for every other agent and for a Claude without it.

## Around the terminals

- Meters at the top of the sidebar: processor, graphics, memory and temperature.
- Usage: what is left of the Claude and Codex limits, when each resets, and a dashboard with history.
- Open files at the bottom of the sidebar. A file opens in a popup over the agents; Escape minimises it.
- `vlad <path>` opens a file in the running window, or adds a folder to the editor and shows it. It makes no space.

## Default shortcuts

| Keys | Action |
|---|---|
| Ctrl+Q | Switch between Agents and Editor |
| Alt+1…9, on macOS Cmd+1…9 | Go to a tab |
| Ctrl+Tab, Ctrl+Shift+Tab | Next, previous tab |
| Ctrl+Shift+T, Ctrl+Shift+W | New terminal, close terminal |
| Ctrl+E | Show the last file, minimise it again |
| Ctrl+Shift+E | Show or hide the sidebar |
| Ctrl+Shift+Plus, Ctrl+Shift+Minus | Terminal text size |

| Ctrl+B | The letter of every session: press it, then the letter ([jumping](12-jumping.md)) |

All other keys reach the program in the terminal.
