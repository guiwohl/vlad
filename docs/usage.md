# Usage

What the usage panel shows comes from two places: the limits the agents tell, and the sessions they keep on this
computer. Vlad reads both and asks no server.

| | Read from |
|---|---|
| Limits of Claude | Its status line, through `vlad agent usage` |
| Limits of Codex | The latest sessions in `~/.codex/sessions` |
| Tokens | The sessions in `~/.claude/projects` and `~/.codex/sessions` |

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
