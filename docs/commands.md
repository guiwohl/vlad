# Commands

`vlad` starts every part and offers every action to people, scripts and agents. The window is a program of its
own, `vlad-window`, which `vlad` starts; a machine without it, such as a server, can use everything else.
Run `vlad --help`, or `--help` after any command, for the full list of arguments.

| Command | Does |
|---|---|
| `vlad` | Opens the window and returns, or focuses the one that is open |
| `vlad PATH` | Opens a file in the window, or adds a folder to the editor and shows it; opens the window first when none is open |
| `vlad tui` | The same product inside this terminal; see [the terminal interface](terminal.md) |
| `vlad core run\|start\|status` | Runs the core here, starts it in the background, says whether it runs |
| `vlad core stop [--stop-working-agents]` | Ends every terminal and stops the core; refuses while an agent works unless told otherwise |
| `vlad bridge` | Joins standard input and output to the core here; `ssh` runs it |
| `vlad space list` | Lists spaces |
| `vlad space add NAME [DIRECTORY]` | Creates a space, in the current directory when none is given |
| `vlad space rename SPACE NAME` | Renames a space |
| `vlad space remove SPACE [--end-tabs]` | Removes a space; refuses while it has tabs unless told to end them |
| `vlad tab list [--space SPACE]` | Lists tabs |
| `vlad tab open SPACE [--agent claude\|codex\|opencode]` | Opens a tab |
| `vlad tab close TAB [--stop-work]` | Closes a tab |
| `vlad tab send TAB TEXT [--no-enter]` | Types text into a tab and presses Enter |
| `vlad config list [SECTION]` | Every setting, its value and what it does |
| `vlad config get\|set\|reset KEY` | One setting; a mistyped key is answered with the closest ones |
| `vlad config path\|edit` | Where the settings file is; opens it in `VISUAL` or `EDITOR` |
| `vlad docs settings [FILE]` | Writes the settings reference, `docs/settings.md` unless told otherwise |
| `vlad agent report working\|waiting\|finished [claude\|codex]` | Called by hooks; a named agent gives its conversation on standard input |
| `vlad agent usage [--chain COMMAND]` | Called by Claude's status line |
| `vlad agent hooks show\|install\|remove [claude\|codex]` | Connects the agents to vlad |
| `vlad update` | Looks for a new version, puts it in place and says what is new, if the [installer](install.md#updates) put this copy there. Then brings the core and the terminals to the program on disk, renews the [hooks](#hooks) of connected agents, and says so or which part stays behind and why; exits 1 when one does, or when it could not look |
| `vlad doctor` | Checks socket, versions, hooks, fonts and the graphics library |

With `VLAD_HOST=user@host` every command acts on the core of that machine, through `ssh`; see
[Remote](specs/01-architecture.md#remote).

A space or a tab is named by its number or by its name. A name shared by two asks for the number.

`vlad config` works with the core stopped, directly on the settings file.
`space`, `tab` and `vlad PATH` start the core when it is not running.

A value that looks like an option goes after a double dash: `vlad config set KEY -- --value`.

## Output and exit codes

Output is for people. `--json`, anywhere before a lone `--`, gives the same answer as JSON;
errors become `{"error": "..."}` on standard error.

| Code | Meaning |
|---|---|
| 0 | Done |
| 1 | It could not be done; the message says why and what to do |
| 2 | Wrong usage |
| 3 | The core cannot be reached |

Shell completion comes from `vlad --completions bash\|zsh\|fish`.

## Hooks

The core puts `VLAD_TERMINAL`, the number of the terminal, in every terminal it opens.
`vlad agent report` and `vlad agent usage` always exit 0 and print nothing on standard output, so they
never fail or slow the agent: outside a vlad terminal, or with no core, they do nothing.
`vlad agent usage --chain COMMAND` gives COMMAND the same input and passes its output through, which
keeps an existing status line working.

`vlad agent hooks install` changes `~/.claude/settings.json` (or `CLAUDE_CONFIG_DIR`) and
`~/.codex/hooks.json` (or `CODEX_HOME`). It keeps everything already there, leaves a copy of the file
as `*.vlad-backup`, and refuses a file that is not valid JSON. `remove` takes out only what vlad added
and restores the status line. Codex runs new hooks only after they are trusted in `/hooks`.

Claude tells a permission through `PermissionRequest`, the moment it asks. That hook runs in the background
(`async`), so it cannot delay, allow or deny anything. `Notification`, which comes about six seconds later, stays for
the questions the other does not cover: forms and links of MCP servers, and the network of sandboxed commands.

Hooks installed by an earlier version are renewed by `vlad update`, for the same program and with a copy of the file;
`vlad doctor` says when that is due. An agent that was never connected is left alone.
