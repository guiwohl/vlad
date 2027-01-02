# Contract

The contract is the only thing the core shares with its clients. It carries meaning, never pixels,
colours or layout. One exception: a window tells how its terminals look, because programs ask.

## Shape

- **Command**: a client asks. It carries a request number and always gets one reply, done or refused
  with a reason a person can read.
- **Event**: the core tells what happened, in the past tense. Nobody replies.
- **Snapshot**: the full state of one subject at a revision. Sent on subscribe and after a gap.

Subjects: `organisation` (spaces and tabs), `terminal`, `glimpse`, `document`, `tree`, `git`, `settings`,
`meters`, `usage`, `jumping`, `editor folders`, `machines`, `conversation`, and `folder tree` and `folder git` for each of those. A client subscribes to what it shows and pays for nothing else.

## Rules

1. The first message on each side is a greeting with the contract version. A different major version
   is refused, never guessed at; the older side gives way.
2. Each subject has a revision that rises by one per event. A client that sees a gap asks for a snapshot.
3. A command names the revision it was based on when order matters. The core refuses a stale one or
   rebases it; it never silently overwrites.
4. Every command is safe to send twice with the same request number.
5. Frames are length-prefixed and limited to 24 MiB. A malformed frame closes that client only. From a side
   with a later minor version, a message nobody here knows is refused or passed over alone, and the
   connection stays.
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

One terminal may be shown in several places, and it has one size at a time:

- A client asks for a size (`Attach`, `Resize`) and never changes its own grid because of that. Its grid changes only
  by `Resized`, at the place this event has among the output, so every client holds the same rows as the core.
- `Attach`, typing and pasting take the lead. Losing the focus does not. `Resize` of a client without the lead is only
  kept until it leads.
- When the client that leads goes away, by `Detach` or by a closed connection, the one of the others that
  attached last leads, and the program is told its size at once.
- The core alone answers a program that asks for reports of its size. Such reports from a client are not passed on.

`Glimpse` is the light way to watch many terminals: the snapshot is the screen as it is now, without
history, and then the same events as `Terminal`. It needs no `Attach`, so watching never resizes a program,
never takes its lead and never marks it as seen. It came with 2.5. Under an older core it is not asked for,
and a client shows the names and states it has from `organisation` without rows.

`Endings` came with it: the terminals whose program has ended, sent whole at once and again whenever a program ends or
starts anew. A client knows with it that a session has ended before it has seen anything of its screen.

`Updates` came with 2.6: where the core stands with a new version, sent whole at once and again whenever it changes. A client
asks to look, to put the ready version in place, to keep it, or to bring the former one back and why.

`Machines` came with 2.7: the list of other machines, sent whole at once, then each change alone. Clients read it from the
core of this machine only. The same subject hands out the published program for another system, fetched and checked by
the core: `ObtainProgram` is asked again while it answers `ProgramArriving`, then `ReadProgram` gives it in pieces.

## Conversations

`Conversation` came with 2.8: what an agent and a person say in one terminal, in Vlad's own words. It is asked for by the
number of the terminal, and every terminal has one: where nothing can be followed, `feed` says so and why.

- **Entries.** The conversation is one list in the order of time: prompts, answers, thoughts, calls of tools, a mark where
  it was compacted and a mark where a turn ended. Each subagent has a list of its own; `Thread` says which one is meant.
  It has the name it was given, what it was sent for, since when it works and its tokens, which `SubagentSpent` renews.
  The identity of an entry says nothing to a client and lasts as long as the session.
- **Pages.** A snapshot holds the newest entries of the main list and a few of each subagent, and `earlier` counts
  those before them. `ReadEarlier` brings the page before an entry. A page ends within a turn when the turn is long.
  An answer that is not yet complete is always whole in the snapshot.
- **Growth.** Running text and running output arrive as what was added. `EntryChanged` carries one entry anew and is
  used where something ends or becomes known, never for each piece.
- **Excerpts.** A prompt, an output or an input may be megabytes long. An `Excerpt` is at most 8 KiB of it, says where it
  begins and how long the whole is. `Excerpt.append` is the one rule by which core and client let a running output grow,
  so both hold the same text. `ReadText` brings the rest in pieces, `ReadDifference` a whole difference, `ReadPicture` a
  picture. A difference that says `Cut` shows only its first lines. What a person is answered is never cut.
- **Lasting.** A finished text, thought, call and turn says how long it took, and `None` where the history of a returned
  session does not tell. For what still runs, a client counts from `at` and `since`, both by the clock of the core:
  `taken_at` in the snapshot is that clock, so the difference to the client's own is known and never guessed.
- **Changes of a turn.** `TurnEnded` counts the files and lines changed by the tools that change files, subagents
  included. What a command of a shell changed is not known and not counted.
- **Anew.** Another session, a rewind, and news that was lost are told by a new snapshot, never by taking entries back.
- **Feed.** `Coming`: the agent starts and has not spoken. `Live`. `Lost`: it spoke and is silent; what was heard stays.
  `NotOffered`: it will not speak, with the reason.
- **Panel.** `OpenInTerminal` says that the agent shows something of its own there and waits for keys.
- **Activity.** `Compacting` is a state of its own, whether the person asked for it or the agent began it.

Before a client offers to allow a change whose difference says `Cut`, it fetches the whole with `ReadDifference`, which
is answered by `Difference`, also while the request is open. Nobody is asked to allow what they could not see.

`ListChoices` tells the models with the efforts of each, which of them is chosen, and the modes of this session. The name
of a choice may be a short one, such as `opus`, while `model` in the snapshot names the one that answers. A mode the session forbids is not
among them, and setting a name that is not among them is refused. `RewindConversation` takes back what was said, never
what was written to files: those go back by the agent's own panel in the terminal. `StopSubagent` and `StopWork` end one
subagent and one command in the background, and nothing else.

A picture of a prompt holds at most 5 MiB, all pictures of one prompt 20 MiB. Beyond that the prompt is refused whole, in
words, and nothing is sent to the agent. A client makes a picture smaller before it sends it. Everything typed after it on
the same connection waits until it has passed.

A command answers once the agent has taken it, and is refused in words when it was not taken or nobody can tell. `Say`
names the moment: at the next step of a running turn, after the turn, or in place of it. With no turn running all three
mean now. A prompt that has to wait is answered with its number in the queue. `Keeper` says who holds it: one that Vlad
holds can be taken back alone, those the agent holds only together.

A request of the agent is settled once. The first answer wins, whether it came from a client or from the terminal;
`AskingSettled` tells everyone by whom, and a later answer is refused as stale.

## Documents

An edit is a replacement of a range at a revision. The client shows it at once and reconciles with the
core's event, so typing never waits for a round trip.

A client may mark where one undo step begins and ends, as vim's insert mode does. Neither a pause nor a
save splits an open step; another client's edit does. A client also says when its window loses focus,
which saves its documents if the person chose that.

A subject whose snapshot does not fit in a frame is told as too large and no longer followed; the client
keeps everything else.

## Folders of the editor

- `EditorFolders` is an ordered list of { number, path }, apart from spaces. `Open` adds a folder, or finds the listed
  one, and answers with its number either way; what is not an existing folder is refused in words. `Remove` only forgets.
- `FolderTree` and `FolderGit` say of such a folder what `Tree` and `Git` say of the folder of a space, with the same
  events and commands.
- `OpenInEditor` opens a file as a document and a folder as a folder of the editor. `OpenPath` is older: it turns a
  folder into a space, and stays for clients that know no folders of the editor.
- All of these came with 2.4. Under an older core the window says that the update has to be finished.

## Order and identity

- An added message raises the minor version. Each side keeps from the other what its version does not know:
  under a 2.0 core a client does without letters to jump by.
  Once a major version is installed somewhere, recorded messages are only added to: a new kind goes at the end of
  its list, and a recorded structure never gains, loses or moves a field. What needs more fields becomes a new
  kind. A changed or removed message raises the major version, which may still change until somebody installs it.
  `INSTALLED_MAJOR` in the lock test names the last installed one.
- `icon` and `colour` of a space, and `SetIcon` and `SetColour` about one, are unread since spaces have avatars. They
  stay so that saved files and older clients keep working, and leave at the next major version. Folders use both.
- Greetings and refusals read the same in every major version, so that two majors can always tell who is older.
- A program that meets a running core of an older major asks that core to leave and starts the new one. Terminals
  stay, because the holder keeps them. It tries this at most six times, then says that an older program keeps
  starting its core. Hooks of agents never replace a core. A core on another machine is updated there.
- A program older than the running core says so; a window starts itself again from disk.
- The core gives each client an identity that is never reused, even after the core restarts. A client
  that reconnects asks for its old one. If it receives another, it must not resend unanswered commands
  blindly.
- What a command changes reaches subscribers before its reply. Later consequences come after it.
- Subscribing again to the same subject asks for a fresh snapshot.
- Subscribing to a subject that does not exist is answered with its absence, and the client stops
  following it. A document that is still shown is the exception: the client opens it again by its path,
  follows its new number and carries over what the person sees.
- A notice tells every client something no subject carries: dropped input, a lost or older holder, an
  unreadable settings file. A client that is not reading keeps one of each. The lasting ones are also told to whoever connects later.
- All ranges in one edit refer to the text before it, sorted and apart. Insertions at one place keep
  their order.
- An index is the place after the moved item was lifted out. Folders and spaces share one numbering.
- Deleting a folder moves its content to where the folder was, announced as moves before the deletion.
  Deleting a space ends or keeps its tabs as the command says. Open documents always stay open.
- Taking the version on disk makes the text that version, saved. Keeping the edited one leaves it unsaved.

## Text that outlives the core

What a person sees on screen is never dropped because the core went away.

- When the returned core holds the text the client last confirmed, waiting edits are sent as they are.
- When it holds an earlier text of the same document, or one that only lacks parts of a text the person
  saw, the client first restores what was lost and asks nothing. This is so when the document was opened
  with unsaved text and the core died before it kept a recovery: the disk then shows less than was seen.
- When it holds a change made elsewhere that touches nothing typed, both stay.
- In any other case the person's version stays whole on screen as a conflict, and nothing is sent until
  the person keeps it or takes the other one. If the core reports a conflict of its own, the person's
  version is sent and that conflict decides.
- `Document.conflict_cause` tells why a choice is asked. `FileChanged`: the file holds another text than
  before. `CoreLostTrack`: the core came back with a text the client cannot account for, and nobody knows
  that the file changed, so an interface must not say that it did.
- A document that cannot be opened again stays on screen and can be edited. The client says why, and
  tries again when it is followed again or the connection returns.

The rules for carrying an edit over another exist twice, in `packages/documents` and
`packages/client`. Both are tested against `docs/specs/rebasing-cases.txt`.

## What a step of the client tells

What a step returns about the text of a document always describes exactly the text it is delivered with.

- A document has at most one text change per step: all of them combined in order, measured in the text
  the interface had before the step. When the document was loaded, `Loaded` stands alone and the text is
  read again. Either comes before anything else told about that document, or right after its new number.
- Between steps only the person's own edits change the text. A choice between two versions and text too
  large to send take effect in the next step, which `wake_at` asks for at once.

## A core that stops answering

A core can hang without closing its connection. A client notices by asking, and it asks as little as it can.

- Something is awaited when a command has no reply yet; typing in a terminal is such a command. After one second
  without a word from the core the client asks a question every core since the first one answers at once: to stop
  showing terminal 0, which does not exist. No reply for two and a half seconds more means that the core is silent.
- A reply to a later command vouches for the earlier ones: a slow command is then slow, not lost, and is not asked about
  again. Any word from the core starts the wait anew, so news alone keeps a busy core from being called silent.
  So does a long message which is still leaving: a core that takes it is alive.
- With nothing awaited the client asks once after thirty seconds without news, and only the core of this machine. While
  meters or a terminal bring news it never asks.
- A client that was itself asleep, stopped or starved looks later than it meant to. More than a second late, it
  gives the core the whole wait again before it judges.
- Silence is not a broken connection. The status stays `Connected`, nothing is sent twice and nothing is taken back: what
  the person does waits and arrives in order. `Connection.is_silent` says it and `AnsweringChanged` tells each turn.
  The first word from the core ends it. If the core dies instead, the rules for a lost core apply.

## Leaving safely

An interface may leave when `Connection.is_settled` is true. It is true only when the core answered every
command, confirmed every edit of every document, also of those being left, and no choice between two
versions is awaited. Unsaved text confirmed by a core that went away counts again only when a core shows
that it holds it. A refused edit is told as `DocumentActed` and no longer counts. Moving a caret never
holds the leaving back. `has_unsent_bytes` says only that bytes wait: bytes sent are not yet confirmed.
