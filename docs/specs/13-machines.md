# Machines

One window, any number of machines. With one machine nothing about Vlad looks or behaves differently.

## Decision

Every machine keeps its own core, holder, sessions, files and settings. The window, `vlad tui` and the commands
hold one `Connection` per machine and show them together. Cores never speak to each other.

- An identifier means something only together with its machine. The pair is a type; a bare identifier never crosses
  from one machine to another.
- One machine that is slow, away or broken affects its own part of the screen and nothing else.
- The list of machines belongs to the core of this machine, like the folders of the editor: subject `Machines`,
  contract 2.7. A core elsewhere needs only 2.6, because it never learns that it is one of several.
- `ssh` does the reaching: its keys, agent, configuration and jump hosts. No port, no encryption, no stored secret of
  our own. An address is what `ssh` accepts: an alias, a host or user@host, with an optional port.

## Standing of a machine

| Standing | A person reads | Offered |
|---|---|---|
| Connecting | Connecting | |
| Connected | how far away it is | |
| Unknown key | the fingerprint, asked once | Trust, Cancel |
| Key changed | that it is not the one ssh knows, and where ssh has it | Try again |
| Key refused | what ssh said, and the ssh-copy-id line | Copy, Try again |
| Without Vlad | Vlad is not installed there | Install |
| Older major | Vlad there is too old | Update |
| Newer major | Vlad here is too old | |
| Unsupported | which system or processor it has | |
| Installing | fetching, sending with how much, placing | |
| Away | what ssh said, when it tries again | Try now |
| Paused | Paused | Connect |

Only the fingerprint a person said yes to is trusted: `ssh` itself is asked to add the key and is answered with that
fingerprint, so another key shown in between is refused. A key that changed is never offered.

A machine that goes away keeps its last known spaces on screen, quiet and marked with its standing. Nothing typed is
sent to another machine.

While another machine is not connected, every command to it is refused at once and nothing waits for it. A command that was
unanswered when the line dropped ends as unknown and is never sent again. Only edits of an open document, with undo and
save, are kept and go on when it returns. The core of this machine keeps what is asked during its short restart.

A line that held for less than 5 s does not count as success: the next attempt waits longer.

The distance is the time from sending a command that changes nothing to its answer, the shortest of three, first measured
2 s after the start and then at most once a minute, only when the program is awake anyway. No core tells its product
version, so none is shown.

## Installing there

Asked of a person, once, naming the machine and the folder. Never automatic.

1. Probe through ssh: system, processor and its features, C library, home, and `vlad` on PATH or in ~/.local/bin.
   A Linux machine that cannot open the window, or that already holds Vlad for servers, is offered Vlad for servers.
2. This machine fetches the published archive for that system and checks it exactly as an update is checked.
3. The archive travels through ssh into a private temporary folder and is put in place as install.sh does, without root.
4. The bridge is started again by its full path, so PATH there never has to be changed.

A Vlad that the installer did not put there is never replaced. A failure in any step leaves the former state there and
says which step failed.
Afterwards that core looks after its own updates; "Update every machine" asks each one.

## On screen

- One machine: no heading, no switcher, no word about machines except "Add machine" in the menu and the settings.
- Two or more: the sidebar has one heading per machine, with its name, its standing and how many agents wait there. Its
  spaces sit under it. This machine comes first and is called "This machine" until renamed.
- Focus: one machine fills the window; spaces, Crypt, editor folders, meters and usage are its own. The switcher at the
  top of the sidebar always says what is in focus, "All machines" included, and shows agents waiting outside of it.
- Meters and usage follow the machine in focus, else the machine of the selected session, and name it.
- A new session or space belongs to the machine of what is selected, or the one in focus.
- Notifications, the Crypt and the breadcrumb name the machine when it is another one.
- Everything is reachable by keyboard: next and former machine, all machines, focus by number.

## Commands

`vlad machine list | add ADDRESS [--name NAME] | remove | rename | pause | connect | install | update [--all]`, and
`--on NAME` for every command that asks a core. `VLAD_HOST` keeps working. The window does not take `--on`.
A paused machine is not reached by `--on`; `connect` ends the pause.
