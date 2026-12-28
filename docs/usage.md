# Usage

What the usage panel shows comes from two places: the limits the agents tell, and the sessions they keep on this
computer. Vlad reads both and asks no server.

| | Read from |
|---|---|
| Limits of Claude | Its status line, through `vlad agent usage` |
| Limits of Codex | The latest sessions in `~/.codex/sessions` |
| Tokens | The sessions in `~/.claude/projects` and `~/.codex/sessions` |

Claude tells its limits only after its hooks are installed. Until a limit of Claude was heard the panel offers
"Connect Claude", which has the core run `vlad agent hooks install claude`; nothing changes without that press. An agent
that was already open has to be opened again. A core older than contract 2.2 cannot do it, and the panel shows the command.

## How it fits

The panel never scrolls. `gui.dashboard.arrangement` divides the size it has into cells, and `heights.blood` holds the
height each part needs. A list shows the rows that fit whole and ends with the sum of the others. When the room is small
the year gives way first, then the machines and the sessions; below that the limits and the spending become two pages.

An agent has a ruler when it tells its limits or was used in the last 30 days; Claude always has one. The names in the
chart are placed by `chart_labels.blood` beside their own line, clear of every line and of each other.

| Key | Does |
|---|---|
| `L`, `S` | The limits, the spending |
| `1` to `4` | 24 hours, 7 days, 30 days, all |
| `H` | Hides or shows the names of the projects |
| `R` | Reads again |
| `Esc` | Shows every project again when one was pressed, otherwise closes |

`dashboard_fit_tests.blood` lays the panel out at every size of window and text and fails when a part needs more room
than its cell.

## What counts as one project

A session belongs to the folder it began in, and its subagents belong with it. Every folder and worktree of a git
repository is that repository. Folders under `/tmp` are one project.

## What is an estimate

- Money: tokens at the public API prices, from the dated table in `presenting/spending`. A model without a known price
  shows none. A cost the agent recorded itself is preferred, until the session goes on after it.
- The share of a limit by project: the limit tells only a total, so its growth is divided by the use seen here.
  What this computer does not explain is shown as Elsewhere.
- The heading of a week: it counts the hours outside `usage.rest_from` and `usage.rest_until`.

A limit that falls before its reset is believed only when a reading at least ten minutes later confirms it.

## What is kept

In the state folder: `usage-history`, `claude-limits` and `limit-trail`. The conversations are not copied; the titles and
the folders of the sessions are.

| Kept | For |
|---|---|
| Tokens by hour | 9 days, then by day |
| Titles and sessions | 31 days after their last message |
| Tokens by day, model and project | Always |
| The course of a weekly limit | The current week, and the peak of the 12 before |

A saved file that cannot be used is set aside as `.unusable` and the sessions are read again. The totals saved before
projects were known are kept; what the sessions no longer hold is shown without a project.

The detail is put together only while the panel is open.
