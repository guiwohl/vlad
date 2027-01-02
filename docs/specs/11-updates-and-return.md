# Updates and return

The person updates and goes on. They never learn that there is a window, a core and a holder, never type a
restart, and find their sessions where they were: after an update, a crash, a logout or a power cut.

## Promise

1. One action updates: a quiet line in the sidebar and in Settings ("Update ready"), or `vlad update`.
2. It takes about a second, says one sentence when done, and asks nothing.
3. No running agent is interrupted when it can be avoided. When it cannot, its conversation comes back.
4. A failed update leaves the former version running.
5. Nothing in Vlad tells a person to restart something Vlad can restart itself.

## What happens

| Part | How it becomes new |
|---|---|
| Window | Saves its place, starts the new program, which opens in the same view, size, tab, scroll and text |
| Core | The new one takes over from the holder; the window waits quietly, without an error, for that moment |
| Holder | Executes the new program in its own place: same process, same children, same open terminals |

- The holder hands itself its terminals and their recent output through one file in memory. Terminals do not
  notice. The new program is tried on that very file first. If it cannot read it, does not start, or does not
  answer within three seconds, the old one goes on and says so.
- A holder too old to do this keeps serving until its last terminal ends. If its protocol is no longer
  understood, its sessions return as after a power cut, waiting first for working agents to finish their turn.
- Every part names its version and what it understands. Unknown messages are refused one by one, never by
  closing the connection.
- A program replaced on disk by any means (package, `just install`) is noticed and offered the same way.
- A version Vlad fetched itself goes through the same door; see below.

## A new version

The core alone looks, never the window. It reads two plain files, `latest.json` and `latest.json.sig`, from the newest
release: a few minutes after it starts, then once a day with some spread, while `updates.check` is on.

```mermaid
flowchart LR
    Look -->|signed, newer, for this system| Fetch
    Fetch -->|whole, sum right| Try
    Try -->|both programs tell the version| Ready
    Ready -->|a person says so| Place
    Place -->|they answer| Done
    Place -->|they do not| Former[Former version]
```

- The signature is Ed25519 over the bytes of `latest.json`. A sum protects against damage, the signature against a changed
  release. Two public keys may be compiled in, so that the key can change. Without one, Vlad never looks.
- The archive arrives in pieces of 2 MiB in `updates/` of the state folder, never more than the list says and never more than
  150 MiB. A broken download goes on where it stopped.
- On Linux only `bin/vlad` and `bin/vlad-window` are taken from the archive, by those exact names; on macOS only plain files
  under `Vlad.app/Contents`. A link or a path that leaves the archive refuses all of it.
- The installer leaves a receipt, `installed` in the state folder: version, path and sum of each program: both, or `vlad` alone
  on a server. The receipt decides which archive an update takes, so a server stays a server. Vlad replaces the programs
  only while the receipt names the running program and every sum still fits. Every other copy is only told of a version.
- Each new program is written beside the former one, which gets a second name. Then a journal, `updates/change`, is on disk
  before the first of two renames.
- On macOS the whole `Vlad.app` is written beside the former one and checked with `codesign --verify`. Then both change
  places in one step, so there is never a moment without a `Vlad.app`. This is the only difference; it lives in `units.blood`.
- On Windows the programs in use [step aside](14-windows.md#installing-and-updating) instead.
- As the core gives way, the former program stays behind for a moment as `vlad core mind`. It waits until the new core has
  answered, for up to 30 seconds. If the new one hangs, it ends every new core first, brings the former programs back and starts them,
  also when another start has already brought them back. A core that answers is never ended.
- `vlad update` waits ten seconds for all of this. What still goes on by then is no failure: it says so and exits 0.

| What goes wrong | What happens |
|---|---|
| No network | Nothing is said; the next try is an hour later. `vlad update` still renews the core and the terminals, says that the look failed, and exits 1 |
| Nothing is published yet | The same as nothing newer |
| The setting is off | Nothing is looked for, unless `vlad update` asks |
| Not signed, wrongly signed | Left alone, and noted in the log |
| The same version or an older one | Nothing |
| The sum is wrong | Thrown away; fetched anew at the next look |
| Longer than the list says | Left alone |
| No room, or no right to write | The former version stays, and the person who clicked reads why |
| Power cut between the two renames | The next start brings the former programs back |
| The new core cannot be executed | The former one goes on and its programs come back |
| The new core ends at once, or does not answer | The former program that minds it brings the former version back and starts it |
| The new core ends three times before it answers | The fourth start brings the former one back. Only a start that holds the claim of the core counts, so asking for a core while one hangs uses up nothing |
| A start still waits for the claim while the new core is given up | It finds its own version refused once it holds the claim, and hands over to the program in place |
| The new window cannot draw | The core brings the former programs back |

A version that was refused is not offered again. The former programs are kept until the new window has opened, or for a day.

If the power goes in the moment between the new core starting and answering, the next start asks the former program to mind it again.
If that core cannot even get as far as counting its starts, nothing is left to bring the former version back. Running the installer again repairs it.

## Return after the end of everything

| What | How it returns |
|---|---|
| Spaces, folders, tabs, order, selection, open files, unsaved text | As they were |
| Agent tab | Its own conversation, resumed |
| Agent typed inside a shell | The same: the shell returns in its folder and the conversation is resumed in it |
| Shell | In its last folder, with its former output above, marked as earlier |
| Any other program | The shell and the output; the command is offered, never run by itself |

- What is needed to return is on disk within two seconds of changing, written so that a power cut leaves the
  former or the new state, never half of one.
- Tabs return without a storm: the visible one first, the others in order, a few at a time.
- An agent that worked when the power went is resumed and waits; Vlad does not send it a message.
- The screen of a conversation is not kept on disk. The agent tells it again, to a renewed core as to one that was lost.
- A conversation that cannot be found says so in its tab and offers the latest of that folder.

## Proof

Real processes, in tests that stay: update with a program counting in a terminal, which misses no number;
update from version 0.1; every part killed at each step; everything killed at once, then return; a broken new
program; a full disk.
