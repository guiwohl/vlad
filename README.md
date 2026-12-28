# Vlad

A manager for coding agents, with a Markdown editor, written in [Blood](https://github.com/anomalyco/blood).

One background process owns everything: terminals, spaces, documents, settings. The desktop app, the
terminal app and the command line are views of it. Closing a window never ends an agent.

Linux only. Version 0.1: see [the plan](docs/specs/08-plan.md) for what works today and what does not.

## What it does

- **Agents:** spaces and tabs for Claude, Codex, OpenCode or any shell. Their state, their limits and the
  load of the machine stay in sight.
- **Nothing dies:** close the window, or lose the core itself, and the programs go on.
- **Files:** the tree of the project, code with its colours, and git changes.
- **Markdown:** you write on the finished page, or beside its source.
- **Three ways in:** the window, `vlad tui` in a terminal, and the command line. All show the same core.
- **Yours:** almost everything is a setting, changed in any of the three. Vim keys are one of them.

## Install

Needs [Blood](https://github.com/anomalyco/blood) 0.0.25, [just](https://just.systems), a C compiler and
wgpu-native 29 in `~/.local/wgpu-native`.

```sh
just install
```

It puts `vlad` and `vlad-window` in `~/.local/bin`, and Vlad among your applications. `just uninstall`
takes them out. `vlad doctor` says what is missing.

```sh
vlad                     # opens the window
vlad notes.md            # opens a file
vlad tui                 # the same inside this terminal
vlad agent hooks install # lets Claude and Codex tell their state
```

## Use

| Guide | About |
|---|---|
| [Commands](docs/commands.md) | The command line |
| [Settings](docs/settings.md) | Every setting and its default |
| [The window](docs/window.md) | How the window works |
| [The terminal interface](docs/terminal.md) | Keys, and what is left to the window |

## Design

| Document | Answers |
|---|---|
| [Vision](docs/specs/00-vision.md) | What Vlad is, and what it refuses to be |
| [Architecture](docs/specs/01-architecture.md) | Processes, packages and who may depend on whom |
| [Contract](docs/specs/02-contract.md) | What travels between the core and its clients |
| [Settings](docs/specs/03-settings.md) | How everything is configured |
| [Agents](docs/specs/04-agents.md) | Spaces, tabs, status, meters, usage |
| [Editor](docs/specs/05-editor.md) | Files, code colours, Markdown |
| [Terminal app](docs/specs/06-tui.md) | The same product inside a terminal |
| [Quality](docs/specs/07-quality.md) | Rules a machine enforces |
| [Plan](docs/specs/08-plan.md) | Build order, checkpoints and risks |
| [Licensing](docs/specs/09-licensing.md) | What may be reused, and from where |

## Licence

Apache 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
