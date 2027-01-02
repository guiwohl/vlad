# A feed from a live Claude Code session

This trial proves that Vlad can follow and steer a Claude Code session while its terminal goes on as always. It runs
the installed program in a private terminal against a made-up service on this machine. No account, no network, no window.

```sh
python3 -B trials/claude-feed/run.py
```

`run.py Core:` runs only the cases that go through the real core, `build/vlad`, with `vlad conversation` as their client.
`VLAD_UNDER_TEST` names another program.

The table it prints has one line for each case that ran: item, route, result, latency. It ends with 1 when a case fails.
Words after the command choose cases by their name: `run.py plan queue`.

Needed: Claude Code 2.1.358, tmux, Python 3. It takes about a minute.

| Variable | Use |
|---|---|
| `CLAUDE_UNDER_TEST` | The program to try, `/usr/lib/claude-code/claude` if not given |
| `TRIAL_FOLDER` | Where the temporary folders go. A place below a `.claude` is refused, since the sessions would read it |
| `TRIAL_AT_ONCE` | How many sessions run at once, 4 if not given; use 1 to measure latency |
| `KEEP_TRIAL` | Keeps the temporary folders |

## The parts

| Part | Use |
|---|---|
| `mod/` | What Vlad gives to the session by `--plugin-dir`: it reports events, asks for answers, carries out orders |
| `vlad_side.py` | Stands for the core of Vlad: the socket the mod connects to |
| `mock_api.py`, `scenes.py` | The made-up service and what its model says |
| `terminal.py`, `rig.py` | The private terminal, and one session with a folder and a home of its own |
| `settings_hook.py` | The way without the mod: hooks given by `--settings` |
| `neighbour/`, `mcp_server.py` | A plugin and a tool server of the person, to see that they go on working |
| `cases_*.py` | The cases |

## The wire

The mod connects to the socket in `VLAD_FEED_SOCKET` and names its tab by `VLAD_TERMINAL`. Without them it is silent.

- `POST /feed` carries numbered events. They are sent again until Vlad takes them, and Vlad drops the numbers it knows.
- `GET /orders` and `GET /answer?request=N` stay open until there is something to say.
- Each start of the mod has an epoch of its own. Numbers begin again with it.
- What waits is bounded. Beyond the bound the mod tells which numbers are lost, and Vlad reads the conversation again.
