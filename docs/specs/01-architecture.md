# Architecture

```
 vlad (GUI)      vlad tui      vlad <command>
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
- An update replaces the core while agents run. A holder with another protocol version keeps serving
  its terminals until they end.

## Who owns what

| State | Owner |
|---|---|
| Spaces, tabs, agent status | Core |
| Terminal output, size, title | Core, from the holder's bytes |
| Text, undo, saved version, conflicts | Core |
| Cursor and selection | Core, one per client, so an edit elsewhere moves them correctly |
| Files, git, settings, meters, usage | Core |
| Selected tab, scroll, focus, open popup, animation | Client |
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
| `vim` | Keys to editing commands | `documents` |
| `usage` | Meter readings, agent limits and token history, from text to figures | nothing of ours |
| `project` | Files, watching and git of one directory | nothing of ours |
| `holder` | The holder process and its protocol | nothing of ours |
| `core` | Use cases, storage, processes, git; wires the domains | domains, `contract`, `holder`, `project` |
| `client` | Connection, reconnection, the local copy of the state | `contract`, `settings` |
| `icons` | Icon names and the drawing behind each one | nothing of ours |
| `gui` | The desktop interface | `client`, `contract`, `settings`, `markdown`, `icons` |
| `tui` | The terminal interface | `client`, `contract`, `settings`, `markdown` |
| `cli` | Commands, and the entry point that starts the rest | all of the above |
| `guard` | The repository's own rules, as a program | nothing of ours |

The table is data: `architecture.toml` holds it and `guard` fails the build when a manifest disagrees.

## Seams

Services stand only where a test already needs a replacement: file system, clock, processes, sockets
and pseudo-terminals. Blood provides most of them. We add none for symmetry.
Icons are named by meaning (`agent.working`, `file.markdown`); only `icons` knows the drawings, so
changing the icon set is a change to one package.
