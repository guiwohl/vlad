# Install Vlad

```sh
curl -fsSL https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.sh | sh
```

It asks nothing and needs no root. On [Windows](#windows) the line is another one.

| System | What it needs |
|---|---|
| Linux, x86_64 with AVX2 | glibc 2.39 or newer, such as Ubuntu 24.04, Fedora 40 or Arch, and a graphics driver with Vulkan |
| Any other Linux on x86_64 or ARM64, such as Debian 12, Ubuntu 22.04 or Alpine | Nothing more. It gets Vlad for servers, without the window |
| macOS 15 or newer, Apple silicon | Nothing more. This is a beta |
| Windows 10 (1809 or newer) or 11, x86-64 | Nothing more. This is a beta |

The installer looks at the processor and the C library and chooses by itself. Vlad for servers is `vlad` alone: the core,
the terminals, every command and `vlad tui`. It needs no library and runs on processors without AVX2. Your window on another
machine reaches it through [`ssh`](specs/13-machines.md). Once installed it stays Vlad for servers, in every update; to
change to the one with the window, take it out and install again.

With the window, it puts `vlad` and `vlad-window` in `~/.local/bin` and Vlad among your applications. On macOS it puts
`Vlad.app` in `~/Applications` and a link to `vlad` in `~/.local/bin`. It checks that what arrived is whole, and that it
starts, before it changes anything.

In a terminal it shows how far the download is. Written to a file or a pipe it says one line, without colour. `NO_COLOR` is
respected.

On macOS Vlad is signed ad hoc, without an Apple account, and few Macs have tried it yet. If macOS refuses to open it, go to System Settings, Privacy & Security, and choose Open Anyway.

The window uses libraries every Linux desktop has: Wayland, xkbcommon, xcb, FreeType, HarfBuzz and Fontconfig. If one is
missing, the installer names it, and `vlad tui` works without it.

## Windows

Open PowerShell, not as administrator, and run:

```powershell
irm https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.ps1 | iex
```

It puts `vlad.exe` and `vlad-window.exe` in `%LOCALAPPDATA%\Programs\Vlad`, adds that folder to your own `Path` and Vlad to the
Start menu. It checks the published sum of what arrived, and that it starts, before it changes anything. In a console it shows
how far the download is, as on Linux and macOS, and `NO_COLOR` is respected there too.

The programs carry no signature that Microsoft knows, so Windows cannot name who made them:

- After a download with a browser, SmartScreen may show "Windows protected your PC" and an unknown publisher. The line above does not
  mark the files as downloaded by a browser, so that window usually does not appear. If it does, compare the sum of your download with
  `SHA256SUMS` on the releases page, and decide for yourself.
- Where Smart App Control is on, or where a company decides which programs run, Windows may refuse Vlad altogether. Leave that
  protection as it is: Vlad cannot run there yet.

To take it out, stop it and run the same script with `-Uninstall`:

```powershell
vlad core stop
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.ps1))) -Uninstall
```

It removes only what it put there. Your settings and sessions stay in `%APPDATA%\vlad` and `%LOCALAPPDATA%\vlad`.
[What is different on Windows](specs/14-windows.md).

## Updates

Vlad looks once a day whether a new version is out, fetches it and tries it. Then it shows one line, "Update ready", with
what is new. One click changes to it, and so does `vlad update`. Your sessions go on. Nothing is installed without you.

- Turn looking off with `vlad config set updates.check false`. `vlad update` still looks when you ask.
- The look is a plain download from GitHub. It says nothing about you or your machine beyond what any download shows.
- A version is taken only when it carries the signature of Vlad and is newer than yours.
- If the new version does not start or does not answer, the one before stays or comes back.
- On macOS all of `Vlad.app` is replaced at once.

A copy that this installer did not put there is never changed: Vlad only says that a version is out, and the installer stops
unless you add `--replace`, or `-Replace` on Windows.

[What happens inside](specs/11-updates-and-return.md#a-new-version).

## Take it out

```sh
vlad core stop
curl -fsSL https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.sh | sh -s -- --uninstall
```

Your settings and sessions stay in `~/.config/vlad` and `~/.local/state/vlad`.

## Build it yourself

On Linux, and on a Mac with Apple Silicon and macOS 15 or later, with:

- [Blood](https://github.com/anomalyco/blood) 0.0.26
- [just](https://just.systems)
- a C compiler; on a Mac, the Command Line Tools of Xcode: `xcode-select --install`
- on Linux only, wgpu-native 29 in `~/.local/wgpu-native`, for the window

```sh
git clone https://github.com/guiwohl/vlad
cd vlad
just install
vlad doctor
```

On Linux, `just install` puts `vlad` and `vlad-window` in `~/.local/bin`, and Vlad among your applications. On a Mac it puts
`Vlad.app` in `~/Applications` and a link to `vlad` in `~/.local/bin`.

`vlad doctor` says what is missing. `just uninstall` takes the programs out. To update, pull and run `just install` again.
Your agents go on: [what happens then](how-it-works.md#replacing-the-core).

To go from a build of your own to the published one, add `--replace`: `... | sh -s -- --replace`.
