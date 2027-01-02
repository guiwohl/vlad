# Architecture

```
 vlad-window     vlad tui      vlad <command>
     │               │               │
     └───────────────┼───────────────┘
                     │  contract, over a Unix socket
                     ▼
              vlad core     every rule, all state
                     │  holder protocol, over a Unix socket
                     ▼
              vlad holder   owns the pseudo-terminals, nothing else
                     │
                     ▼
          claude, codex, shells
```

## Two background processes

The core changes with every release and is written in a pre-alpha language, so it will crash or
restart. The holder exists so that this never ends an agent. It opens pseudo-terminals, keeps the
recent output of each one, and hands both to whichever core connects. It has no feature of its own,
so it almost never needs an update.

- The first client starts the core; the core starts the holder. Each is a singleton guarded by a lock.
- A restarted core lists the holder's terminals and rebuilds each screen from the kept output. So does a
  core that lost its connection: only a program the holder no longer has is shown as ended.
- Stopping the core ends its programs and tells the holder to leave once it holds nothing.
- An update replaces the core while agents run. A core that finds another program where its own was
  installed waits until the file is whole and the new program answers, waits for a pause in typing,
  saves, and executes it in its own process. A program that does not work is noted in the log and not
  used. A window or command that knows more than the running core asks it to leave and starts its own.
- Once the core is the program on disk, it asks the holder to become it too. The holder tries it with the real
  handover, a file in memory whose layout has a version, and then executes it in its own process. Terminals,
  the lock, the sockets and the core's connection stay open across the change. It waits until no request is
  half received, and tries each file on disk once.
- A holder tells what it can in `holder-1.standing` beside its socket: that it can renew itself, and which
  program it refused and why. The core never sends the request to a holder that did not tell.
- On Windows a holder cannot be handed over; it goes on as it was until it holds nothing ([why](14-windows.md#terminals)).
- A holder with another protocol version keeps serving its terminals until they end.

## Two programs

| Program | Holds | Needs |
|---|---|---|
| `vlad` | The commands, the core, the holder, the bridge and the terminal interface | The C library only, so it runs on a server |
| `vlad-window` | The desktop window | On Linux wgpu, Wayland and the font libraries; on macOS and Windows only the system |

`vlad` starts `vlad-window`, found beside itself and then on `PATH`, as a process apart from the terminal. The
prompt returns once the window says it is up. A window that is not installed, or lacks a library, is
answered in plain words that also name `vlad tui`. The window starts the core with `vlad core start`.
A test reads the libraries `vlad` is linked to and fails when one of them draws.

## Who owns what

| State | Owner |
|---|---|
| Spaces, tabs, agent status | Core |
| The folders of the editor | Core, in `editor-folders.json`, apart from the spaces |
| Terminal output, size, title | Core, from the holder's bytes |
| Text, undo, saved version, conflicts | Core |
| Cursor and selection | Core, one per client, so an edit elsewhere moves them correctly |
| Files, git, settings, meters, usage | Core |
| The list of machines | Core of this machine |
| Selected tab, folder in use, scroll, focus, open popup, animation | Client |
| Fonts and colours on screen | Client, from settings the core sends |

A client can be killed at any moment without losing work.

## Packages

Each package is a territory with one reason to change. Domain packages declare `caps: []`, so the
compiler refuses any that touch a file, a clock, a process or the network.

| Package | Job | May depend on |
|---|---|---|
| `contract` | Messages, identifiers, versions, framing | nothing of ours |
| `settings` | The settings catalogue, validation, layering | nothing of ours |
| `agents` | Spaces, tabs, status rules | nothing of ours |
| `documents` | Text, undo, cursors, conflicts | nothing of ours |
| `markdown` | Source to blocks, and editing rules of Markdown | nothing of ours |
| `diagrams` | Mermaid text to a drawing without colours: read, laid out and measured | nothing of ours |
| `vim` | Keys to editing commands | `documents` |
| `usage` | Meter readings, agent limits and token history, from text to figures | nothing of ours |
| `conversation` | The conversation of an agent in our own words, and what each event makes of it | nothing of ours |
| `cursor_request` | Whether a program has asked for a cursor shape, read from its output | nothing of ours |
| `project` | Files, watching and git of one directory | `machine`, `ordering` |
| `machine` | What the operating system tells and does: processes, private folders, shared memory, the trash; one form each for Linux, macOS and Windows | nothing of ours |
| `mac_desktop` | The calls to AppKit and Core Text: light and dark, less motion, the folder panel, the names of fonts | nothing of ours |
| `windows_desktop` | The calls to Win32 for the window: light and dark, less motion, the folder dialog, the names of fonts, notices, and waking the window when a socket has something | nothing of ours |
| `renewal` | Noticing that the running program was replaced on disk, and executing it again in its place | `machine` |
| `releases` | Reading and checking a published version, fetching it, putting it in place and bringing the former one back | nothing of ours |
| `holder` | The holder process and its protocol | `machine`, `renewal` |
| `core` | Use cases, storage, processes, git; wires the domains | domains, `contract`, `holder`, `machine`, `project`, `releases`, `renewal` |
| `client` | Connection, reconnection, the local copy of the state | `contract`, `machine`, `settings` |
| `presenting` | What a person is told, without drawing it: figures of meters and limits, token history, rows and questions of spaces, the selected tab, search in text, words of Vim keys | `contract`, `vim` |
| `icons` | Icon names and the drawing behind each one | nothing of ours |
| `avatars` | The drawing a name gives a space, in ten families, and the mark of Vlad | nothing of ours |
| `session_bus` | The small client of the session bus: its address, its messages, one line to it | nothing of ours |
| `folder_picker` | Asking the desktop for folders through its portal, over the session bus | `mac_desktop`, `session_bus`, `windows_desktop` |
| `desktop_motion` | Hearing from the desktop's portal how much motion the person wants | `mac_desktop`, `session_bus`, `windows_desktop` |
| `gui` | The desktop interface | `client`, `contract`, `cursor_request`, `settings`, `documents`, `vim`, `markdown`, `diagrams`, `icons`, `avatars`, `presenting`, `renewal`, `folder_picker`, `desktop_motion` |
| `tui` | The terminal interface | `client`, `contract`, `machine`, `settings`, `documents`, `vim`, `markdown`, `presenting`, `standings` |
| `cli` | The entry point of `vlad`: commands, core, holder and terminal interface | all of the above except `gui` |
| `opening` | Opening the window: what it shows first, starting the core, noticing and becoming a new version | `client`, `contract`, `desktop_motion`, `folder_picker`, `gui`, `machine`, `renewal` |
| `window` | The entry point of `vlad-window` on Linux and macOS | `client`, `contract`, `desktop_motion`, `folder_picker`, `gui`, `mac_desktop`, `machine`, `opening`, `session_bus` |
| `windows_window` | The entry point of `vlad-window` on Windows | `client`, `contract`, `desktop_motion`, `folder_picker`, `gui`, `machine`, `opening`, `windows_desktop` |
| `workbench` | Programs only this repository runs: the comparison of pictures, the core alone, a program that is renewed, the speed of the holder | `contract`, `core`, `gui`, `holder`, `machine`, `releases`, `renewal` |
| `guard` | The repository's own rules, as a program | nothing of ours |

The table is data: `architecture.toml` holds it and `guard` fails the build when a manifest disagrees.

## Seams

Services stand only where a test already needs a replacement: file system, clock, processes, sockets
and pseudo-terminals. Blood provides most of them. We add none for symmetry.
Icons are named by meaning (`agent.working`, `file.markdown`); only `icons` knows the drawings, so
changing the icon set is a change to one package.

## Remote

The core of this machine keeps a list of others, reached through `ssh`: [Machines](13-machines.md). A client holds one
`Connection` per machine in a `Fleet`, which steps each one alone and labels every change with its machine. Running
`ssh` stands behind two services of `client`: `Lines`, one byte stream per machine, and `Errands`, one command per
machine that ends by itself. What to look for there, what to offer and what `ssh` meant are functions over text.

With `VLAD_HOST` set to a host name or `user@host`, the window, `vlad tui` and the commands speak to
the core of that machine. The client runs `ssh -T -o BatchMode=yes -- HOST vlad bridge` and the
contract travels through its pipes; nothing above the byte stream knows the difference. There is no
port of our own and no encryption of our own.

- `ssh` never prompts, so the host must accept a key or an agent. What `ssh` says on failure is the
  explanation shown.
- `vlad` must be on the `PATH` of a command run over `ssh` on the other machine. `vlad bridge` starts
  the core there when needed. `VLAD_INSTANCE` is not carried across.
- A connection that breaks is opened again with the same delays as a local one.

What a core elsewhere cannot do:

| Not possible | Why, and what to do |
|---|---|
| Open a file or folder of this machine | Paths belong to the core's machine. Commands take only paths that start with `/`, and do not check them here |
| `vlad config path` and `edit`, and changing settings while the core is unreachable | The settings file is over there; run these through `ssh` |
| Check the socket in `vlad doctor` | Run `ssh HOST vlad doctor` |
| Report an agent or a status line across machines | Hooks always speak to the core of the machine their terminal runs on |

Clipboard pictures and file contents already travel as bytes in the contract, so they need nothing more.
