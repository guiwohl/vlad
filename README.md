# Vlad

A manager for coding agents, with a Markdown editor, written in [Blood](https://github.com/anomalyco/blood).

One background process owns everything: terminals, spaces, documents, settings. The desktop app, the
terminal app and the command line are views of it. Closing a window never ends an agent.

Linux only. Under construction: see [the plan](docs/specs/08-plan.md) for what works today.

## Documents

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
