# Trial: Codex and Vlad live on one thread

Runs the installed Codex against a local mock of the model, joins its terminal and a second client of our own on one
app server, and prints what each side sees of the other: item, route, result, latency. It also starts the Vlad of this
worktree with two Codex tabs and reports what Vlad saves about them.

```
python3 trials/codex-feed/run.py
```

A first run builds `build/vlad`, so `blood` needs the same environment as `just build`. Name cases to run only those,
for example `python3 trials/codex-feed/run.py threads rewind`. The harness has its own tests:
`cd trials/codex-feed && python3 -m unittest`.

## What it needs

Linux, Codex 0.180.0 at `/usr/lib/openai-codex/bin/codex` with the Arch wrapper at `/usr/bin/codex`, Python 3, tmux,
git and `unshare`.

## What it cannot touch

Everything runs in new user, network and process namespaces with loopback alone: no real service can be reached, and
every process ends with the run. `HOME`, `CODEX_HOME`, the XDG folders and `VLAD_INSTANCE` are temporary, made under
`~/.cache/vlad-trials/codex-feed` (Codex refuses a home under `/tmp`) and removed afterwards. No window opens: terminals
are panes of a private tmux server.

`FEED_TRIAL_BASE` moves that folder, `FEED_TRIAL_KEEP=1` keeps it. Screens and the table are written to `out/`.

## Reading the table

A row is what one run observed. A latency runs from the act on one side to its sight on the other, over a mock, so it
holds the cost of the route and none of a model. A row which starts with `NOT SHOWN` proves nothing and fails the run.
