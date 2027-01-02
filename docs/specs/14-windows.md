# Windows

Vlad runs on Windows 10 (1809 or newer) and 11, x86-64, as a native program: no WSL and no layer that imitates Unix. What the
system does differently lives in `machine`, `holder`, `renewal`, `windows_desktop` and `windows_window`; the domains do not know
about it. The programs start at `cli.on_windows.main` and `windows_window.main`, because Blood provides layers only at an entry.

## Private sockets

A socket of Unix does not exist here. A door is a file in `%LOCALAPPDATA%\vlad` with the port of a listener on 127.0.0.1 and the
process that keeps it. Any program of the computer can reach a port, so both sides look at who is there:

- who connects asks the system which process keeps that port, and refuses one that is not the process in the file or not of
  the same person;
- once connected it asks again, and hangs up if the port went to another program meanwhile, before a byte is said;
- who accepts asks which process connected, and hangs up unless it is of the same person. That process is held while it is
  asked, and must have begun before the line did: a number the system gave to another program in between does not pass.

The core, the holder and the window keep the same kind of door, so the check lives in the door and none can forget it. A visitor
that says nothing costs the window no wait: it is heard bit by bit between frames and hung up on after a second. A socket that
wakes the window cannot also be waited on, and Windows gives that trait to every line it accepts; so the window lets go of its door
while it takes a visitor in, and holds it again after.

The folder is private when only the person, the system and the administrators may enter it. Vlad makes its own folders with those
three and nothing inherited, and opens no door in another. A Vlad run as administrator and one that is not
cannot look at each other, so they do not meet.

## Terminals

The holder opens a pseudo console (ConPTY) for each terminal. Three threads carry the bytes to a line that the holder waits on like
any other; when the system has no thread to give, the program never runs and the terminal is refused. Ctrl+C is typed, not sent as
a signal.

Closing a terminal ends the program and everybody who uses its console. Who left the console goes on: a Vlad core, a holder or a
window started from inside a terminal outlives it, with the terminals of its own. That is what Linux does with a program in a session
of its own (`setsid`). A job would hold them all, and closing one tab would end every terminal of the other core.

A pseudo console belongs to the process that made it and cannot be handed over. So **a holder never becomes a new program while
it holds terminals**. It says so in its standing file, goes on as it was, and leaves after its last terminal ends, whether or not a core came back to it
in between; the next one is of the new version. The core and the window do become new: they start the new program and end themselves, so their process
number changes. The new one first waits for the former to be gone, or it would find its door still taken and leave.

## A core on another machine

`ssh.exe` speaks through pipes, and a pipe cannot wake a window. Two threads carry its bytes to a line that can, one line for
each machine. The first time a machine is met, `ssh` asks `vlad.exe` itself whether it knows the key
(`SSH_ASKPASS`): the answer is yes only for the fingerprint the person approved. No shell takes part.

`vlad tui` waits for its console and for every line at once: each line rings the same event, because the wait of Blood takes none
here. A notice carries the machine beside its tab, as on a Mac.

A console of Windows asks for keys as presses and releases. The terminal interface learns only of presses, so it adds the release
itself; without it the console takes the second of two equal letters for a key held down and doubles it.

Windows as the machine that is reached is not supported: `vlad bridge` says so.

## Places

Inside Vlad a path starts with `/`. On the drive of the person's home it is `/Users/ana/garden`; on another it names the drive
first: `/D:/work`. Commands and the folder chooser also take `D:\work`; the path field of the sidebar takes only `/D:/work`.

| On Linux | On Windows |
|---|---|
| `HOME` | `USERPROFILE` |
| `XDG_RUNTIME_DIR`, `XDG_STATE_HOME` | `LOCALAPPDATA` |
| `XDG_CONFIG_HOME` | `APPDATA` |
| `SHELL` | Windows PowerShell |

Programs in a terminal get the environment of Windows, untouched.

## Agents

The [agent screen](15-agent-screen.md) is not offered on Windows: a mod reaches the core through a Unix socket, and there is
none it could use. The terminal of the agent works as always, and a screen of it says why it shows nothing.

An agent installed by npm is a script, `claude.cmd`. The holder finds it by its name and runs it through `cmd`, and Vlad
looks through that `cmd` at the program it carries. `cmd` reads the line before the script does,
so every word and the path of the script go in quotes, where `& | < > ^ ( )` mean nothing, and `!` means nothing because delayed
expansion is turned off (`/v:off`), whatever the person set for `cmd`. A quote, a percent sign and a line break are read even
in quotes, so a word or a path with one is refused.

Claude runs a hook in Git Bash, or in PowerShell without it; Codex may use another shell. So the line of a hook has no word that
they read differently: `C:/Users/ana/AppData/Local/Programs/Vlad/vlad.exe agent report working claude`. A path that needs quotes
goes through `powershell -NoProfile -Command`, which costs each hook the start of a PowerShell. A status line of the
person is kept in letters no shell reads (`--chain-encoded`) and runs in the shell that called Vlad.

## Installing and updating

A running `.exe` can be renamed, not deleted. It can be replaced once its file has a second name. So the program in use gets the
name of the former one as well, `.vlad.former.exe`, and one rename puts the new one over the used name: whenever the power goes out,
there is a whole `vlad.exe` to start, and the core that starts settles the rest. What is still run steps aside as
`.vlad.still-used-1.exe` at the next change and is deleted once nobody runs it: a holder may need it for days.
The system goes on calling the running program by the name it was started with, which now belongs to the new file. So each program
opens its own file when it starts and compares that one, and the holder writes which file it is beside its door.
The new core is another process, so its number says nothing about it. The former core writes the number and the moment of birth of the
one it starts, and each new core adds itself, in `updates/new-cores`; the pair is never given twice. The former program minds that
list. Only the word that the version answered counts, not that somebody listens. It is written again until it stays, since a scanner may
keep the file for a moment; a file that cannot be read is not taken for one that is gone. While one of the new cores lives it has the
same 30 seconds as elsewhere, so a slow scan costs nothing. Given up, all are ended, and looked for again until none is left, before
the files go back and the former core starts. If one cannot be ended within 15 seconds, the files stay as they are.
`vlad update` says when open terminals stay with the version before; here that is no failure.
The rest is [as elsewhere](11-updates-and-return.md#a-new-version), with `vlad-windows-x86_64.zip`.

`scripts/install.ps1` writes the same receipt as `install.sh`, and beside it `installed-files`: the Start menu entry, the licence
files and whether it was the one that added the folder to the `Path`. Before it moves anything it writes `installing`, the programs
that come and those that were there, so an installer that is stopped anywhere is recognised by the next one, which finishes the work,
and by `-Uninstall`. A step that fails puts both programs back, and the licence files, the
Start menu entry and the `Path` as they were before that run. A program that cannot be put back stays beside its place as
`.vlad.still-used-1.exe`, and the installer says where. Taking Vlad out follows those lists and nothing else.

A terminal hears what is typed in pieces of at most 4096 bytes. Windows takes a key or a mark of a paste that is cut in two for other
keys, so the holder never ends a piece inside one, and hands over the next only when the one before was read.

The runtime of C is linked in, because a Windows without developer tools may not have `VCRUNTIME140.dll`. The icon and the version
of the programs come from their `package.blood`; the version there follows `PRODUCT_VERSION`.

## What is less than elsewhere

- PowerShell does not tell the system when it changes folder, so Vlad knows only where a terminal started.
- Temperature and the graphics card have no meter, and the files a program holds open are unknown.
- An idle window draws nothing by itself. A cursor that blinks draws twice a second for its first minute, and a meter each time its
  reading changes. Without a graphics card Windows draws with the processor, and each frame costs up to half a second of it.
- The programs carry no signature Windows knows: [what it says about that](../install.md#windows).
- `ui.desktop` of Blood does not compile here: the compiler refuses the assembly in a header it includes. `windows_desktop`
  does that work.

## Proof

`.github/workflows/windows.yml` builds both programs and runs these trials, each with its own home and instance.

| Trial | What it shows |
|---|---|
| `scripts/windows/session-trial.ps1` | One PowerShell stays the same process, with its variables, while the core is killed and started again, and while `vlad.exe` is replaced |
| `scripts/windows/window-trial.ps1` | The window opens, takes accents, Ctrl+C, arrows and paste, follows light and dark, chooses a folder, and becomes new; its pictures are kept with the run |
| `scripts/windows/remote-trial.ps1` | A core behind a real `sshd`: another fingerprint is refused, the approved one is kept, and typing is measured from the key to the picture: `ssh` added 2 ms to a median of 156 ms, nearly all of it drawing without a graphics card |
| `scripts/windows/several-trial.ps1` | This machine and two behind `sshd` in one window: each hears only what is typed for it, typing is measured once, one goes away and returns by itself while the others work, and `vlad tui` shows all three |
| `scripts/windows/strangers-trial.ps1` | A second account of the computer, made for the trial and removed after it, is heard neither by the window, nor by the core, nor by the holder |
| `scripts/windows/holder-trial.ps1` | What a script hears of words made to run something else, and pastes and keys longer than one piece, on the code of the holder itself |
| `scripts/windows/idle-trial.ps1` | Every change of the picture and the processor time over 30 seconds; without cursor and meters there is none |
| `scripts/windows/agent-trial.ps1` | Stand-ins `claude.cmd` and `codex.cmd` start by name, and the lines of their hooks work in Git Bash, both PowerShells and `cmd` |
| `scripts/windows/leaving-trial.ps1` | A core started from a tab outlives the tab, and an outdated holder leaves after its last terminal though its core was killed and came back; the only program of an outdated holder, once ended, starts again |
| `scripts/windows/install-trial.ps1` | Installing, two updates with a live terminal, a stranger's signature, a version that does not start, and taking it out, from a shelf with a throwaway key |
| `scripts/windows/unanswered-trial.ps1` | A new core that ends at once, one that hangs before it listens, one that listens and never answers, and one that hangs while a client keeps asking for a core: each is ended, the former version answers again and a terminal lives through all; one that takes 15 seconds to begin is waited for |
| `scripts/windows/broken-install-trial.ps1` | An installer whose second move or receipt fails changes nothing, not even files of others in its places; a program that cannot be put back is kept; and one stopped at work is finished by the next or taken out whole |

The `sshd` of the trials runs as a service, as on a real computer: outside one, it opens a console window on the desktop for each session.
Each trial watches the desktop from its beginning, tells which programs Vlad started, and fails when a console window appears, with the
processes it comes from. Nothing is typed while the window of Vlad is not in front.

They change the theme of the account, move the pointer, and the last ones change `ssh` and the `Path`. They belong on a throwaway machine.
