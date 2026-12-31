# Windows

Vlad runs on Windows 10 (1809 or newer) and 11, x86-64, as a native program: no WSL and no layer that imitates Unix. What the
system does differently lives in `machine`, `holder`, `renewal`, `windows_desktop` and `windows_window`; the domains do not know
about it. The programs start at `cli.on_windows.main` and `windows_window.main`, because Blood provides layers only at an entry.

## Private sockets

A socket of Unix does not exist here. A door is a file in `%LOCALAPPDATA%\vlad` with the port of a listener on 127.0.0.1 and the
process that keeps it. Any program of the computer can reach a port, so both sides look at who is there:

- who connects asks the system which process keeps that port, and refuses one that is not the process in the file or not of
  the same person;
- who accepts asks which process connected, and hangs up unless it is of the same person.

The folder is private when none of the groups that hold everybody may enter it. A Vlad run as administrator and one that is not
cannot look at each other, so they do not meet.

## Terminals

The holder opens a pseudo console (ConPTY) for each terminal and puts the program in a job, so closing the terminal ends all of
it. Three threads carry the bytes to a line that the holder waits on like any other. Ctrl+C is typed, not sent as a signal.

A pseudo console belongs to the process that made it and cannot be handed over. So **a holder never becomes a new program while
it holds terminals**. It says so in its standing file, goes on as it was, and leaves after its last terminal ends; the next one
is of the new version. The core and the window do become new: they start the new program and end themselves, so their process
number changes.

## Places

Inside Vlad a path starts with `/` and is on the drive of the person's home: `/Users/ana/garden`. A folder on another drive
cannot be a space or a folder of the editor yet. A junction inside the home leads there.

| On Linux | On Windows |
|---|---|
| `HOME` | `USERPROFILE` |
| `XDG_RUNTIME_DIR`, `XDG_STATE_HOME` | `LOCALAPPDATA` |
| `XDG_CONFIG_HOME` | `APPDATA` |
| `SHELL` | Windows PowerShell |

Programs in a terminal get the environment of Windows, untouched.

## What is less than elsewhere

- PowerShell does not tell the system when it changes folder, so Vlad knows only where a terminal started.
- Temperature and the graphics card have no meter, and the files a program holds open are unknown.
- The theme that follows the system is still called by its name on Linux in the settings.
- The window learns of a core on another machine only once a second: a program's pipe cannot wake it.
- Without a graphics card Windows draws with the processor, and each frame costs about half a second of it.
- `ui.desktop` of Blood does not compile here: the compiler refuses the assembly in a header it includes. `windows_desktop`
  does that work.

## Proof

`.github/workflows/windows.yml` builds both programs and runs two trials, each with its own home and instance.

| Trial | What it shows |
|---|---|
| `scripts/windows/session-trial.ps1` | One PowerShell stays the same process, with its variables, while the core is killed and started again, and while `vlad.exe` is replaced |
| `scripts/windows/window-trial.ps1` | The window opens, takes accents, Ctrl+C, arrows and paste, follows light and dark, chooses a folder, and becomes new; its pictures are kept with the run |

The second one changes the theme of the account and moves the pointer. Run it only on a machine nobody is using.
