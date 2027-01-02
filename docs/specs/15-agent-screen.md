# The agent screen

A session of an agent has two views: the terminal it runs in, and a screen of Vlad's own over it. One key turns from
one to the other at any moment, also in the middle of an answer. This document says what holds for both.

## One program, two views

- The agent's own interactive program runs in its terminal, as always. It is the only process of the session.
- The screen never starts, ends or resumes an agent by itself. Turning the view changes what is drawn and nothing else.
  Only the person can ask for a session that began without its screen to be reopened with it, see below.
- Nothing the person wrote is lost by turning: what stands unsent in the screen stays there, and so does what stands
  unsent in the terminal.
- A session whose feed is missing shows its terminal and says why. The screen never guesses.

## Where the conversation comes from

| | Claude Code | Codex |
|---|---|---|
| Live text, thinking, tools, subagents | A mod of Vlad, given to this session alone by `--plugin-dir` | The app server the terminal program is connected to |
| Permissions, questions, plans | The same mod, which waits for the answer while the dialog stays in the terminal | Requests of the app server |
| Prompts | The mod fills the box, the key Enter sends | `turn/start` and `turn/steer` |
| Commands, model, effort, compaction | The mod | The app server |
| Stop, permission mode | The keys Esc and Shift+Tab | The app server |
| History of a session that returns | Asked of the mod | `thread/resume` |
| The end of the program | The terminal | The app server and the terminal |
| Without the feed | Terminal only | Terminal only |

`trials/claude-feed` proves every line for Claude Code, by itself and through the core (`run.py Core:`), and is run against
each new version of it. What it taught:

- Text pasted from four lines on reaches the model as pasted content, not as the words of the person. Hence the box.
- A prompt the mod submits by itself is told to the model as the word of a plugin. It is never used.
- A plan is approved only together with its input. Without it the answer is dropped in silence.
- A mod whose file changes is loaded again at once. Each version of Vlad gives its own folder.
- The permission mode is a value the agent keeps for its mods. Each change of it is told at once, also one made by a key
  in the terminal. Vlad shows a mode only after the agent has said it.
- Orders go to the newest session of a tab alone.
- An agent that goes on after its end, or that the mod no longer remembers, is at work again at its first line. Its name
  and description come from the record Claude keeps of it beside the session, which is written a moment after it begins,
  so the core looks up to five times. Until then, or without a record, it is called by its first words or by a number.
- What an agent used is told step by step, so its tokens reach only as far back as what the mod remembers.

`trials/codex-feed` does the same for Codex. What it taught:

- The agent lives in the server of its tab, not in the terminal, and outlives it. The core starts both and ends both.
- The title of the terminal is the only sign of which conversation it shows. It is set to begin with the thread, and a
  session that runs this way does not carry the title the person chose.
- A new conversation tells nothing until it is joined, and it can be joined only after its first turn began.
- A rewind asked for by Vlad leaves the removed turn on the terminal. Rewinding is done in the terminal.
- The question whether to carry out a plan, an aside by `/side` and the queue of the terminal are known to the terminal
  alone. They are shown by the living terminal over the conversation.
- The daemon all tabs share is never used, since nothing tells which of its conversations belongs to which tab.

No file of the person is changed for this. A status line of their own goes on working.

What the feed of Claude Code does not tell, so the screen does not claim it:

- The output of a command while it runs. It comes whole when the command ends.
- What was thought before a session was taken up again, and how long a turn took then. Times come from the transcript, and
  an entry the transcript does not name has the time of the one before it.
- The pictures of an earlier life of the core. Their place and size are kept, and reading one says that it is gone.
- A model or effort that is set from the screen becomes the agent's own default, as with its own commands.

### How the feed is kept private

| Guard | What it does |
|---|---|
| `feed.sock`, 0600, in a folder 0700 | Nobody but the person, and root, can open it |
| The user of the other side, asked of the system | A caller of another user is hung up on at once |
| The process of the other side, asked of the system | Only the process of the terminal's agent is heard, or one of its next three generations. Once one has introduced itself, only that very process |
| The epoch | An order or an answer goes to the running mod that introduced itself last, never to a former one |
| A request is settled once | A second answer is refused, and an answer names the request it is for |

A stranger gets 403 and changes nothing. More is not claimed: a program of the same person can already type into a
terminal through the socket of the core, as it could into any terminal. No text of a conversation is written to a log, nor to
the disk by Vlad: after the core was renewed or lost, the mod tells the conversation again, at most 4 MiB, the newest first.
A prompt Vlad keeps for later is kept by the mod as well, so it is not lost with the core.

The mod is written to `claude-mod/<version>` in the runtime folder of the instance, where the version is taken from its own
text. Windows has no socket a mod can reach, so there the feed is `NotOffered`, and terminals work as always.

### A second agent

`claude_feed` in the core is the only place that knows a word of Claude: it turns lines into `Told` and orders into lines.
`conversations` keeps the screens, queues, answers and wishes, and knows no agent. Codex becomes a second adapter beside it.

The core owns the feed, since it is where the agent runs: the same screen works for a machine over SSH. It keeps a
conversation in Vlad's own words, and clients know nothing of Claude or Codex.

A client meets the conversation as the subject `Conversation` of the contract (see `02-contract.md`): the newest entries
at once, earlier ones by pages, running text as it is added, large outputs, differences and pictures when asked for. So
a slow line carries only what is new, and no client has to take a whole conversation because one letter was added.

`agents.screen` decides whether a session is given the feed. It is off by default, and off means that the agent is
started exactly as without the screen. A session that runs when it is turned on shows its conversation from its next start, or once it is reopened.

### Reopening a session that began without its screen

Where such a session has no conversation to show, its switch offers to reopen it, and the person decides. Claude is ended
by the keys a person uses, Ctrl+D twice, and goes on in the same tab: one Vlad started is started again as after a restart
of Vlad, one typed in a shell is typed again by that shell with the words it was started with. Both are given the mod and
`--resume` with their conversation.

- What Claude does, and which conversation it holds, is read from the file it keeps for its own process. Without that
  file, without a record of the conversation, or when another tab holds it too, nothing is done. A Claude nothing was said
  to has nothing to keep and begins anew.
- Nothing is ended while Claude works, waits for an answer, has commands in the background, or has unsent words in its
  box. The box is read from the terminal. For the first and the third Vlad offers to wait and reopen it when it finishes.
  With words in the box Ctrl+D does nothing, so words typed in the last moment are safe as well.
- A Claude that does not end within eight seconds goes on as it was. One that does not come back leaves its tab ended,
  with its last words and the key that starts it again. It never begins another conversation in its place.
- A first prompt given at the start is not sent again. Words that Vlad does not know, or that may hold a secret, are not
  typed: it says so, and the person starts it again.

All such sessions are reopened by one act, `vlad agents reopen` or the button under the agent screen in Settings, which is
there only while the setting is on. The core first looks at each of them and tells three numbers: at rest and reopened now,
reopened when they finish, and left alone because the conversation or the start is not known for sure. Nothing is ended
before the person has agreed to the numbers. Each session then follows the rules above, and at most three are ended at the
same time.

A shell tab is given the socket and, by `CLAUDE_CODE_PLUGIN_DIRS`, the folder of the mod, so a Claude the person types
there has the screen as well. Folders the person names in that variable stay, before the one of Vlad. The variable is not
documented by its maker; `run.py "in a shell"` proves it. Only the Claude in front of the shell is heard: not one that
prints with `-p`, one that another agent or a script runs, one in the background, or one below tmux. When it ends, or is
put to sleep, the tab is a plain terminal again.

## Everything the terminal can do

Every item of the terminal is in one of three classes, and the list is kept in this repository and checked by a test
against the commands the installed agent names:

1. **Native.** Vlad has its own drawing for it.
2. **Set in.** The agent draws it in the terminal alone, such as signing in, trusting a folder or a rare panel. The
   screen then shows that part of the living terminal in a sheet over the conversation, with the keys going to it, and
   closes it when the agent is done. Nobody has to turn the view for it. The terminal keeps its size. Escape goes to
   the agent. The button of the sheet and the switch leave without closing the panel, and a line in the conversation
   then says that the agent waits in the terminal. An agent that has not begun to speak after a few seconds is set in
   too, since it may be asking to sign in or to trust a folder.
3. **Not there.** Empty. An item may not be released in this class.

A command Vlad has never heard of is set in, so a new version of an agent never lacks anything.

## The box where the person writes

It is one surface. From top to bottom: what waits, the pictures, the draft, and one row of controls.

- **What waits.** One line for each message, four at most before they scroll, and how many there are. A message Vlad keeps
  can be taken back.
- **Pictures.** Two rows at most before they scroll. Each fills its frame. The cross that takes one away stands inside it,
  top right, and shows while the pointer or the focus is on it. Backspace in an empty draft takes the last one away.
- **A picture, large.** A click or Enter on a picture, in the box or in a message, opens it over the whole window on a dark
  ground, as large as it fits and never above its true size. The wheel, + and - zoom, a drag moves, Left and Right go
  round the pictures of the same message, Ctrl+C copies. Escape, a click beside it and the cross close it. It grows out of
  the small one in 140 ms, and only fades with reduced motion. Pictures are decoded beside the drawing. One whose file is
  gone says so.
- **Model and effort.** One control and one panel. Up and Down go through models, Left and Right through efforts, Enter takes,
  Escape leaves, and typing looks for a model. A choice shows as on its way until the agent confirms it. The agent does
  not tell which efforts a model knows, so a refusal is told in the panel.
- **Context.** A ring that follows every step of the main agent. It turns amber from 75 % and red from 90 %, and only then
  has a number. Nothing is drawn while the agent has not told how much there is room for.
- **Send and stop.** One control in one place. It sends when there is something to send, and else stops the agent.
- **The light.** While the agent works, one light in the red of Vlad travels round the whole rim of the box, corners
  included, at one speed by the length of the rim: once in 3.5 seconds, with a long tail and a soft head. It follows the
  clock and not the frames, and only its own layer is drawn anew. It comes and goes by fading, where it is. With reduced
  motion the rim stands softly lit. At rest it is not there and nothing is drawn.

## What the screen does better

- The place on the page never jumps. It follows the end only while the person is at the end.
- A change to a file is shown as a difference before it is allowed.
- The answer is never folded away. Only the work between is.
- The permission mode is the one of the session. The screen never chooses a freer one.
- A request which arrives while the person types waits for a pause, and never takes their keys.

## Words of others

T3 Code is a model for this screen and carries the MIT licence. Parts taken over name it in `NOTICE`. Its name, signs
and dress are not used.
