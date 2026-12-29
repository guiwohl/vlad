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
- A downloaded version is checked against its published sum before it replaces anything, and the former
  programs are kept until the new ones have answered. Looking for a new version happens once a day, sends
  nothing about the person, and can be turned off.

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
- A conversation that cannot be found says so in its tab and offers the latest of that folder.

## Proof

Real processes, in tests that stay: update with a program counting in a terminal, which misses no number;
update from version 0.1; every part killed at each step; everything killed at once, then return; a broken new
program; a full disk.
