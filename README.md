<p align="center">
  Claude, Codex and your shells, all in one window.<br>
  Close the window. They keep working.
</p>

<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/pictures/cover-dark.svg">
    <img src="docs/pictures/cover-light.svg" alt="Vlad" width="480">
  </picture>
</h1>

Vlad is an agents manager and Markdown editor for Linux.

- **Your agents outlive the window.** They also survive a crash of Vlad and an update of it.
- **You see who needs you.** A mark in the sidebar and a notification, the moment an agent stops to ask.
- **Any session is two keys away.** Press `=`, then its letter.
- **It works in a terminal too.** `vlad tui` shows the same sessions, over SSH as well.
- **Markdown is edited on the finished page.** Or beside its source, with Vim keys if you like.
- **Your limits stay in sight.** So do the tokens each project spent.
- **It is small.** A native program of 25 MB, with no browser inside.

## Install

```sh
git clone https://github.com/guiwohl/vlad && cd vlad && just install
```

There is no package yet, so this builds it. [What the build needs](docs/install.md).

## Use

```sh
vlad agent hooks install              # agents tell Vlad when they need you
vlad space add notes ~/notes          # a space is a folder and its sessions
vlad tab open notes --agent claude    # or codex, opencode
vlad                                  # open the window
```

| Keys | |
|---|---|
| `=` then a letter | Go to that session |
| `=` `Space` | Go to the next agent that needs you |
| `Ctrl+Shift+T` | New terminal |
| `Ctrl+E` | Show or hide the last file |
| `Ctrl+Q` | Switch between agents and editor |

## Before you try it

This is version 0.1. It runs on Linux only and has no plugins, on purpose. If you want
panes you can split any way you like, tmux is still the better choice.

## Learn more

[How it works](docs/how-it-works.md) ·
[Commands](docs/commands.md) ·
[Settings](docs/settings.md) ·
[In a terminal](docs/terminal.md) ·
[Usage](docs/usage.md) ·
[The window](docs/window.md) ·
[Design](docs/specs)

Written in [Blood](https://github.com/anomalyco/blood). [Apache 2.0](LICENSE), with [notices](NOTICE).
