# Vision

Vlad keeps coding agents alive and visible, and lets one person read and write Markdown beside them.

## Decisions

- One background core owns the state. Interfaces render what it sends.
- Three interfaces: desktop (GUI), terminal (TUI), command line (CLI). None knows the others exist.
- Linux and macOS. The core and its clients may one day sit on different machines, over SSH.
- Opinionated: no plugins. Behaviour is ours; taste is configurable.
- Almost everything a person might want to change is a setting, reachable from GUI, TUI and CLI.
- New project. It shares no code, state or process with Winc Domains, Herdr or herdr-core.

## Not in version 1

Running or debugging code, a terminal inside the editor, rich editing of source code, PDF, Word and
EPUB previews, plugins, macOS, Windows. SSH is designed for, not built.
