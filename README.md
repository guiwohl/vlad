<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/pictures/cover-dark.svg">
    <img src="docs/pictures/cover-light.svg" alt="Vlad" width="480">
  </picture>
</p>

<p align="center">
  Vlad is an agents manager and code editor for Linux, macOS and Windows<br>
  Written in <a href="https://github.com/anomalyco/blood">blood</a>
</p>

<p align="center">
  <b>Linux</b> ready &nbsp;·&nbsp; <b>macOS</b> beta &nbsp;·&nbsp; <b>Windows</b> beta
</p>

https://github.com/user-attachments/assets/23aca22a-cf94-47b1-bef5-0de93913879a

<h1></h1>

- **Your agents outlive the window.** They also survive a crash of Vlad and an update of it.
- **You see who needs you.** A mark in the sidebar and a notification, the moment an agent stops to ask.
- **Every session on one wall.** `Ctrl+Shift+A` opens the Crypt, where they all run side by side.
- **Any session is two keys away.** Press `Ctrl+B`, then its letter.
- **All your machines in one window.** Add one by its SSH name and Vlad installs itself there. Show them all, or only one.
- **It works in a terminal too.** `vlad tui` shows the same sessions, over SSH as well.
- **Markdown is edited on the finished page.** Or beside its source, with Vim keys if you like.
- **Your limits stay in sight.** So do the tokens each project spent.
- **It wears your theme.** 52 are built in, dark and light, and each is tried on the whole window before you keep it.
- **It is small.** A native program in a 12 MB download, with no browser inside.

## Next to the others

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/pictures/comparison-dark.svg">
  <img src="docs/pictures/comparison-light.svg" alt="Package, time to open and memory at rest. With a window: Vlad 12.1 MB, 457 ms, 59 MB; Herdr app 40.1 MB, 820 ms, 93 MB; Orca 234.8 MB, 3.1 s, 778 MB. In a terminal: vlad tui 12.1 MB, 115 ms, 7.1 MB; Herdr 30.3 MB, 347 ms, 28 MB; tmux 0.6 MB, 40 ms, 4.8 MB.">
</picture>

| | Vlad | Herdr app | Herdr | Orca | Rex | tmux |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Window on Linux | ✓ | ✓ | no | ✓ | no | no |
| Works inside a terminal | ✓ | no | ✓ | – | – | ✓ |
| Shows which agent waits for you | ✓ | ✓ | ✓ | ✓ | ✓ | – |
| Code editor | ✓ | view only | – | ✓ | view only | – |
| Markdown edited on the finished page | ✓ | – | – | ✓ | – | – |
| Git changes | ✓ | ✓ | – | ✓ | – | – |
| Plan limits and tokens | ✓ | by a mod | – | ✓ | – | – |
| Split panes | no | ✓ | ✓ | ✓ | ✓ | ✓ |
| Git worktrees | no | ✓ | ✓ | ✓ | – | – |
| Plugins | no | ✓ | ✓ | ✓ | ✓ | – |
| macOS | beta | ✓ | ✓ | ✓ | ✓ | ✓ |

– means we did not find it in their documentation. Rex has no window for Linux, so it was not
measured. [How we measured, and the sources](docs/comparison.md).

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.sh | sh
```

On Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.ps1 | iex
```

It asks nothing and needs no root or administrator. New versions are offered in the window and installed with one click.
[What it needs, and how to build it yourself](docs/install.md).

On macOS Vlad is signed ad hoc, without an Apple account, and few Macs have tried it yet. On Windows it carries no signature
Microsoft knows, and so far it was tried only on test machines.

## Use

```sh
vlad agent hooks install              # agents tell Vlad when they need you
vlad space add notes ~/notes          # a space keeps sessions together
vlad tab open notes --agent claude    # or codex, opencode
vlad machine add my-server            # a machine you reach with ssh
vlad                                  # open the window
```

| Keys | |
|---|---|
| `Ctrl+B` then a letter | Go to that session |
| `Ctrl+B` `Space` | Go to the next agent that needs you |
| `Ctrl+Shift+A` | Open or close the Crypt |
| `Ctrl+Shift+T` | New terminal |
| `Ctrl+E` | Show or hide the last file |
| `Ctrl+Q` | Switch between agents and editor |

## Before you try it

This is version 0.2. Linux is ready, macOS and Windows are betas.
There are no plugins, on purpose. If you want panes you can split any way you like, tmux is still the better choice.

## Learn more

[How it works](docs/how-it-works.md) ·
[Commands](docs/commands.md) ·
[Settings](docs/settings.md) ·
[In a terminal](docs/terminal.md) ·
[Usage](docs/usage.md) ·
[The window](docs/window.md) ·
[Design](docs/specs)

[Apache 2.0](LICENSE), with [notices](NOTICE).
