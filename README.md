<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/pictures/cover-dark.svg">
    <img src="docs/pictures/cover-light.svg" alt="Vlad" width="600">
  </picture>
</p>

A manager for coding agents, with a Markdown editor, for Linux.

- **Agents do not end with the window.** Close it, or let Vlad's core crash: they go on.
- **One core, three ways in.** The window, the terminal and the command line show the same sessions.
- **Two keys to any session.** Press `=`, then its letter.

## Install

Version 0.1, built from source. It needs [Blood](https://github.com/anomalyco/blood) 0.0.25,
[just](https://just.systems), a C compiler and wgpu-native 29 in `~/.local/wgpu-native`.

```sh
just install   # puts vlad and vlad-window in ~/.local/bin
vlad doctor    # says what is missing
```

## First five minutes

```sh
vlad agent hooks install               # lets Claude and Codex tell what they are doing
vlad space add notes ~/notes           # a space is a folder with its sessions
vlad tab open notes --agent claude     # or codex, opencode; without --agent, a shell
vlad                                   # opens the window
```

| Keys | |
|---|---|
| `=` then a letter | Go to that session |
| `=` `Space` | Go to the next agent that needs you |
| `Ctrl+Shift+T` | New terminal |
| `Ctrl+E` | Show the last file, hide it again |
| `Ctrl+Q` | Switch between agents and editor |

## How it works

```mermaid
flowchart TD
    window["<b>vlad-window</b><br/>the window"]
    subgraph vlad["vlad"]
        tui["vlad tui<br/>in a terminal"]
        command["vlad ...<br/>one command"]
        core["<b>core</b><br/>every rule, all state"]
        holder["<b>holder</b><br/>keeps the terminals open"]
    end
    agents["claude, codex, opencode, shells"]

    window <-->|"local socket"| core
    tui <-->|"local socket"| core
    command <-->|"local socket"| core
    core <-->|"local socket"| holder
    holder <-->|"keys and output"| agents
```

There are two programs, `vlad` and `vlad-window`. The core and the holder are `vlad` running in the background.
The core decides and remembers; the others show and ask. The holder only keeps terminals open, so the core can
crash or be updated while your agents work. [How Vlad works](docs/how-it-works.md) tells the rest.

## Find your answer

| I want to... | |
|---|---|
| do it from a script | [Commands](docs/commands.md) |
| change a key, a colour or a behaviour | [Settings](docs/settings.md) |
| use it over `ssh` or inside tmux | [The terminal interface](docs/terminal.md) |
| reach the sessions of another machine | [Remote](docs/specs/01-architecture.md#remote) |
| know where the usage numbers come from | [Usage](docs/usage.md) |

| How does... | |
|---|---|
| an agent survive a crash, an update, a power cut? | [How Vlad works](docs/how-it-works.md) |
| Vlad know that an agent waits for me? | [Agents](docs/specs/04-agents.md#status) |
| each session get its letter? | [Jumping](docs/specs/12-jumping.md) |
| the window work inside? | [The window](docs/window.md) |
| the code stay in separate parts? | [Architecture](docs/specs/01-architecture.md) |

What is not proven yet: [the plan](docs/specs/08-plan.md#status). Every design document: [docs/specs](docs/specs).

## Licence

Apache 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
