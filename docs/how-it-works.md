# How Vlad works

Vlad is several small processes instead of one. Each can stop, crash or be replaced without taking the others
with it. This page explains the idea; the exact rules are in the [architecture](specs/01-architecture.md) and the
[contract](specs/02-contract.md).

## The processes

```mermaid
flowchart TD
    subgraph clients["Clients: they show and ask"]
        window["window<br/>(vlad-window)"]
        tui["terminal interface<br/>(vlad tui)"]
        command["command<br/>(vlad ...)"]
    end
    core["<b>core</b><br/>(vlad, in the background)"]
    holder["<b>holder</b><br/>(vlad, in the background)"]
    claude["claude"]
    codex["codex"]
    shell["shell"]

    window <-->|"contract"| core
    tui <-->|"contract"| core
    command <-->|"contract"| core
    core <-->|"holder protocol"| holder
    holder <--> claude
    holder <--> codex
    holder <--> shell
```

Two programs are installed. `vlad-window` is only the window and needs a graphics library. `vlad` is everything
else and needs only the C library, so it also runs on a server.

| Process | Owns | Starts |
|---|---|---|
| Client | What one person sees now: selected tab, scroll, open panel | The core, when none runs |
| Core | Spaces, tabs, status of agents, text of open files, settings, usage | The holder, when none runs |
| Holder | The open terminals and their recent output | The programs in the terminals |

There is one core and one holder, however many clients are open.

## How they talk

- **Client and core** speak the *contract*: messages with a version, over a Unix socket, which is a private file only
  your user can open. A client sends a command and gets one answer. The core sends events to every client that follows
  the subject, so two clients always show the same.
- **Core and holder** speak a much smaller protocol, over a socket of its own: open, type, resize, close, and the output.
- **Holder and program** share a pseudo-terminal, the same thing any terminal window gives to a program.

The contract carries meaning, never pixels. That is why a window and a terminal can show the same core.

## From a key to the screen

```mermaid
sequenceDiagram
    participant W as Window
    participant C as Core
    participant H as Holder
    participant P as Program

    W->>C: key typed in this terminal
    C->>H: the same bytes
    H->>P: written to its terminal
    P->>H: output
    H->>C: output, with its position
    C->>C: update its copy of the screen
    C->>W: output, with its position
    W->>W: draw
```

The core keeps a copy of every screen, so a client that arrives late gets the whole picture at once. The position
tells each side which bytes it already has.

Text in the editor is different: the client shows an edit at once and agrees with the core afterwards, so typing
never waits.

## What survives

| What ends | What happens to your agents |
|---|---|
| A client | Nothing. Open another and it shows the same |
| The core | They go on. An open client starts a new core, which rebuilds the screens from what the holder kept |
| The holder | They end, because their terminals close. Their tabs stay |
| The machine | They end, and come back as below |

`vlad core stop` is the way to end everything on purpose. It refuses while an agent works, unless told otherwise.

## Replacing the core

```mermaid
sequenceDiagram
    participant D as Program on disk
    participant C as Core
    participant H as Holder
    participant W as Window

    Note over H: programs run all the time
    C->>D: is there another program where mine was?
    D-->>C: yes, and it answers when tried
    C->>C: wait for a pause in typing, then save
    C--xW: connection closes
    C->>C: become the new program, in the same process
    C->>H: which terminals do you hold?
    H-->>C: these, with their recent output
    W->>C: connect again
    C-->>W: everything as it is now
```

A new program that does not work is noted in the log and not used. A window whose core speaks a later contract
replaces itself too, and returns to the same view.

Then the core asks the holder to become the same program. The holder writes its terminals and their recent output into a
file in memory, and starts the new program once on trial: it must read that file and find every terminal open. Only then
the holder executes it in its own process, so programs keep their parent and their terminal, and the core stays connected.
They stand still for that moment, well under a second. If the trial fails, the holder goes on as it was, notes why in its
log, and does not try the same file again.

A holder from before this existed cannot do it. It goes on until its terminals end or the computer restarts.

`vlad update` first takes a new version if one is out, then asks for all of this now, waits up to ten seconds, and says that
everything is current, that the change is in place and finishes by itself, or which part stays behind and why. See [Updates and return](specs/11-updates-and-return.md).

## After a power cut

The core saves what it needs shortly after each change. When it starts and the holder has none of the old terminals,
it opens them again, the ones on screen first and a few at a time.

| Tab | Returns as |
|---|---|
| Claude, Codex | Its own conversation, resumed. It waits for you |
| Shell | In its last folder, with its earlier output above |
| Claude or Codex typed inside a shell | The shell, and the conversation resumed in it |
| Another program typed inside a shell | The shell, with the command written and not run |

How a conversation is found again: [Conversations](specs/04-agents.md#conversations).

## How the core knows what an agent does

Claude and Codex can run a command when something happens to them; this is called a hook.
`vlad agent hooks install` adds one that runs `vlad agent report`.

1. The core gives every terminal it opens a number, in the variable `VLAD_TERMINAL`.
2. The agent begins to work, asks you something or finishes, and runs the hook.
3. The hook sends the state and that number to the core.
4. The core marks the tab, and every client shows it.
5. No hook tells that you answered. The core sees [your answer and the agent going on](specs/04-agents.md#when-a-question-is-answered).

Without hooks the core reads other signs, in [this order](specs/04-agents.md#status). What the installation changes in
your files: [Hooks](commands.md#hooks).

## A core on another machine

```mermaid
flowchart LR
    client["client<br/>(your machine)"] <-->|"ssh"| bridge["vlad bridge<br/>(other machine)"]
    bridge <-->|"local socket"| core["core<br/>(other machine)"]
```

A client keeps one such line for each machine of [the list](commands.md), and each line fails and returns by itself. Cores
never speak to each other. `vlad machine install` fetches and checks the program here and sends it through `ssh`.
Outside the list, with `VLAD_HOST=user@host`, a client runs `vlad bridge` there through `ssh`. The bridge copies bytes between the two
and understands none of them. No port is opened. The limits are listed in [Remote](specs/01-architecture.md#remote).

## How the code is divided

An arrow means "may use".

```mermaid
flowchart TD
    window["window"] --> gui["gui"]
    cli["cli"] --> tui["tui"]
    cli --> core["core"]
    gui --> client["client"]
    tui --> client
    gui --> presenting["presenting"]
    tui --> presenting
    client --> contract["contract"]
    presenting --> contract
    core --> contract
    core --> holder["holder"]
    core --> domains["plain rules:<br/>agents, documents,<br/>markdown, vim, usage,<br/>settings, icons"]
    gui -->|"some"| domains
    tui -->|"some"| domains
```

- An interface never uses the core's code. It knows only the contract.
- The plain rules cannot touch a file, a clock, a process or the network: the compiler refuses it. So they are tested alone.
- The holder uses only `renewal`, the small package that changes a program in its place, so it has few reasons to change.

The drawing leaves out the smaller arrows. The complete list is [architecture.toml](../architecture.toml), and the build
fails when a package goes beyond it. What each package does: [Packages](specs/01-architecture.md#packages).
