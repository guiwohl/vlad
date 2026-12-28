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
