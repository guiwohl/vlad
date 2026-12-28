# Contract

The contract is the only thing the core shares with its clients. It carries meaning, never pixels,
colours or layout.

## Shape

- **Command**: a client asks. It carries a request number and always gets one reply, done or refused
  with a reason a person can read.
- **Event**: the core tells what happened, in the past tense. Nobody replies.
- **Snapshot**: the full state of one subject at a revision. Sent on subscribe and after a gap.

Subjects: `organisation` (spaces and tabs), `terminal`, `document`, `tree`, `git`, `settings`,
`meters`, `usage`. A client subscribes to what it shows and pays for nothing else.

## Rules

1. The first message on each side is a greeting with the contract version. A different major version
   is refused with instructions, never guessed at.
2. Each subject has a revision that rises by one per event. A client that sees a gap asks for a snapshot.
3. A command names the revision it was based on when order matters. The core refuses a stale one or
   rebases it; it never silently overwrites.
4. Every command is safe to send twice with the same request number.
5. Frames are length-prefixed and limited to 8 MiB. A malformed frame closes that client only.
6. A slow client never slows the core. Its queue is bounded; when it fills, pending events become one
   snapshot.
7. Nothing assumes the same machine: no shared memory, no file descriptors, no paths the client opens
   itself. Images and files travel as bytes.
8. The socket belongs to the user, mode 0600, and the peer's user is checked.

## Terminals

Terminal output travels as the original bytes with their offset. That is already a contract every
terminal understands, and each client draws it natively. Attaching sends a replayable snapshot of the
screen and history, then the bytes after it. The size is the one of the client that last used the
terminal.

## Documents

An edit is a replacement of a range at a revision. The client shows it at once and reconciles with the
core's event, so typing never waits for a round trip.

A client may mark where one undo step begins and ends, as vim's insert mode does. Neither a pause nor a
save splits an open step; another client's edit does. A client also says when its window loses focus,
which saves its documents if the person chose that.

A subject whose snapshot does not fit in a frame is told as too large and no longer followed; the client
keeps everything else.

## Order and identity

- The version stays 1.0 until the first release; the recorded contract may be rewritten until then.
- The core gives each client an identity that is never reused, even after the core restarts. A client
  that reconnects asks for its old one. If it receives another, it must not resend unanswered commands
  blindly.
- What a command changes reaches subscribers before its reply. Later consequences come after it.
- Subscribing again to the same subject asks for a fresh snapshot. An acknowledgement covers
  everything up to its revision.
- Subscribing to a subject that does not exist is answered with its absence, and the client stops
  following it.
- A notice tells every client something no subject carries: dropped input, a lost or older holder, an
  unreadable settings file. The lasting ones are also told to whoever connects later.
- All ranges in one edit refer to the text before it, sorted and apart. Insertions at one place keep
  their order.
- An index is the place after the moved item was lifted out. Folders and spaces share one numbering.
- Deleting a folder moves its content to where the folder was, announced as moves before the deletion.
  Deleting a space ends or keeps its tabs as the command says. Open documents always stay open.
- Taking the version on disk makes the text that version, saved. Keeping the edited one leaves it unsaved.
