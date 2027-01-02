# The window

How `packages/gui/app` works. The agreed design is in [specs](specs/01-architecture.md).

## One loop

| Step | Where |
|---|---|
| Wait for the desktop, the core or the next moment that matters | `Shell.patience` |
| Turn what arrived into messages | `routing.blood`, `Shell.hear_core` |
| Change the state and name the effects | `State.update` |
| Carry out the effects | `Shell.perform` |
| Draw, only when something changed | `Shell.draw_frame` |

`State.update` touches no window, file or process, so its rules are tested with `client.MemoryMachines`.
Views are functions of the state. The core's descriptor wakes the same wait as the keyboard.

Output of a program may arrive faster than it can be drawn. After a frame caused only by output, the loop
rests three times as long as that frame took, and keeps reading. A key is always drawn at once.

## What is followed

What is on screen: the terminal of the selected tab, or the shown document with the files and changes of the
folder the editor uses. The last file stays followed while minimised, so it returns at once with its cursor, scroll and unsaved words.
A hidden terminal is replayed when it returns. The machine and the usage are followed only while something shows them.

## Keys

A shortcut is looked up once, in `routing.blood`, by where the keyboard is: a terminal, a text or the
rest of the window. Shortcuts of the text itself go to `gui.text`. While Vim keys are on and the text
has the focus, Vim is asked before the shortcuts it shares, such as Ctrl+W.

The sidebar takes the keyboard when it is used and gives it back with Escape. While a shortcut is being
recorded on the settings page, every key belongs to the recorder.

The jump key (`keys.jump`, Ctrl+B or one character) is asked before the shortcuts, only while a session has the keyboard;
see [jumping](specs/12-jumping.md). The window sleeps after it and wakes once, a second later, to draw the panel of what
may follow. When letters lie over the terminal, the height of that panel is kept free below them from the start.

## Breadcrumb and sidebar

The top of the window says where the person is, and the last part is the strong one: space and tab over a terminal;
the folder in use, folders and file in the editor. Folders in the middle give way first when the window is narrow.

| In the breadcrumb | |
|---|---|
| Press a part, or `keys.breadcrumb` | Lists what stands beside it: spaces, tabs, open files, or the content of a folder |
| Up, Down, Home, End, Enter | Walk the list and pick. Escape gives the keyboard back |
| Left, Right | Go to the list of the part before or after |
| Middle press on a tab or an open file | Closes it, through the same question as its shortcut |

The three dots at the top of the sidebar open what concerns the whole window: the sidebar itself, the usage, the last
file, the search of sessions, the settings and their shortcuts, and first of all an update that is ready. With the sidebar hidden they stand before the breadcrumb,
so there is always a way back. The settings grow out of them. Only what can be done now is listed, with the keys in use.
Escape returns the keyboard and the focus to where they were.

Tabs are put in order in the tree of the sidebar: by dragging, or with Alt and the arrows.

A click anywhere on a folder or a space folds and unfolds it; a space without tabs is opened instead. Enter goes to
the space, as does "Go to space" in its menu. A folder that closes over the space in use carries the selection. Its counters and its closed icon arrive when the
movement ends. The sidebar warns in words as well as in colour. Each space is known by
its avatar, a drawing its name alone decides; `appearance.space_avatars` chooses the family. With Bots, the first of them, the
light of the visor also tells whether the space works, waits for you or has ended something you have not seen. Only folders have an icon
and a colour to choose.

`sidebar.items` chooses how the spaces look. Lines are the compact tree with its guides. Cards are not a tree: nothing
moves in by its depth, and every session is a card of the full width with two lines, its name, then its program and what
it does (only what it does where there is little room). A space is the heading of its cards, with their number. A folder is a
quiet label above its spaces and says the folders around it: "Work / Client projects". What comes after a folder but is
not in it stands under a rule, and a space whose folder is not the label above it says that folder beside its name.
Whatever is closed or empty is one card that says what it holds and how many sessions wait or finished. A click anywhere
on a heading, a label or a closed card opens and closes it; its arrow shows only under the pointer or with the keyboard.
A session that waits has a ground and words in the colour of waiting, in its usual place.

A space dropped on a section joins the folder of that section, above or below it; dropped under the last card it leaves
every folder. The line that shows where it lands stands beside the section it will belong with.

`Arrangement` (`gui/sidebar`) alone knows where each row begins and ends, for both looks. `placings_of` decides, for
cards, what each row is and how far it stands from the one above. The gap between two cards belongs half to each.

## Several machines

With one machine nothing here is seen but "Add machine…" in the menu and the Machines page of the settings. With more, each
has a heading in the sidebar with its name, how it stands and the agents that wait there. Focus on one, by its heading, the
switcher or `keys.focus_machine_1` to `_9`, and spaces, Crypt, folders of the editor, meters and usage are of that machine.
The switcher tells how many agents wait outside.

`State` holds a `client.Fleet` and one machine at hand. What names a tab, terminal, file or request and may outlive a change of
machine is a `client.OnMachine`; what was shown is let go and forgotten by `take_up`. The figures, terminals and files of
another machine are followed only while shown. Settings, updates of this program and the list belong to this machine.

A machine that is away keeps its last known spaces, quiet. What is typed or asked of it is refused at once by a card; only
edits of an open file are kept for its return. Closing waits only for machines that can be reached, and asks at once, naming
machine and file, when one out of reach has unsaved changes. Becoming new and taking a machine off the list ask the same.
An answer that comes after the person typed elsewhere moves nothing. A new space starts in the
home of that machine, or in the folder of its first space while the home is unknown. The aliases offered come from `Host`
lines of `~/.ssh/config`; an `Include` is not followed.

## Folders of the editor

`editor_folders.blood` holds which folder is used, `folder_menu.blood` its list. Nothing drawn or asked for the editor reads
a space. In the list, arrows walk, Enter chooses and Delete removes, as the trash does; the list stays open for the next.

"Add folder" is an errand: `folder_picker` asks the desktop's portal (`org.freedesktop.portal.FileChooser`) and the
window draws on meanwhile. One picker is open at a time, and closing the window closes it. The picked folders are added
in order and the last one is used. Without a portal, or with the core on another machine, a card names `vlad <folder>`.
`FolderAsker` says who asked, so the answer goes back there: the editor, or the form of a space.

## Making a space

A space begins with its folder. "Choose…" in the form is the same errand; a dismissed picker changes nothing. The path
stays visible and can be typed. Without a portal the form says so and waits for a path; with the core on another machine
there is no button, for the picker would show the wrong computer. The name comes from the folder and follows it until
the person types one; a cleared name is filled in again by the next folder.

The form stays until the core answers. A refusal or a lost connection is told in the form, with every word kept; if the
form is gone, a card tells it. "Change folder…" of a space uses the same field.

With no space yet, the window shows the mark of Vlad, one sentence and "Choose a folder", which opens the picker at once
and then the filled form, so Enter makes the space. Meters and limits keep their room empty until they are known.

## The Crypt

`keys.crypt` (Ctrl+Shift+A), "Crypt" in the three dots, or the jump key and then a full stop show every session on one wall.
The key is free in Vlad, in shells and in Claude Code, and A is for all. The same key, Escape or the cross return to where the person was. The window opens the way it was closed: the mode is kept in `appearance.opens_on`, as the width of the sidebar is kept in a setting.

| On the wall | |
|---|---|
| Arrows | Walk to the nearest session that way |
| Enter, or a click | Goes into the session |
| Typing | Keeps the sessions with those words in their name or the name of their space; Backspace takes a letter back, Escape all of them |
| Wheel | Moves a wall taller than the window |
| Right press | The menu the session has in the sidebar. Renaming goes into the session and offers its name there |
| The plus beside a space | A new session in it |

`gui/crypt` holds the rules without drawing: `Arrangement` finds the columns that give the largest cell, and scrolls when
cells would be smaller than can be read; `Camera` says where everything stands on the way between the terminal and the wall;
`neighbour` walks. The order is the order of the sidebar and never follows a status.

The movement is one number, from 0 at the terminal to 1 at the wall, so it turns back from wherever it is. The rectangle of
the open session goes from its pane to its cell while its letters go from their size to between 0.5 and 0.65 of it. One scale
serves the whole wall: the widest at which most sessions neither cut their lines nor leave rows empty (`scale_showing`). It is
chosen when the cells in sight have been read or change their size, never because a program prints. The sidebar folds by the
same number. The open terminal keeps its size, and so do all the others: nothing on the wall resizes a program, takes its
lead or marks it as seen. With reduced motion the two pictures, both still drawn whole, fade into each other by `Fade`, and the
rims are still.

Every cell in sight has a `Glimpse`: a screen fed by the subject of that name in [the contract](specs/02-contract.md), with its
letters set at the size they rest at. Cells out of sight are not followed, and leaving ends all of it. The rows of the session
entered stay until its own terminal has been replayed. Only the chosen cell has a full cursor. Which sessions have ended is
known from `Endings` before anything is seen of them. A core that does not know the subject leaves the cells with names and states.

Working has a light that travels along the rim, waiting an amber rim that breathes, finished a still green one. The words in
the caption say the same. The heading of a space wears its mark from the sidebar, with the same light in its visor. Idle and
ended rows are dimmed, less on paper than in the dark, and ordinary text never falls under 4.5 to 1.

## Panels

The last file, the usage and the settings float over the window. Each grows out of what opened it and returns there:
`Origins` is read from the scene when a key or button goes down, never during the movement. Without an origin on screen
the panel grows from the middle. The same key, Escape and a press outside minimise it; pressing again on the way turns
it back. The terminal beneath stays alive and keeps its size. Escape first ends what a text is in the middle of (a Vim
mode, a menu of blocks).

The text of the last file is laid out for the panel at rest and only scaled while it moves. In the panel a Markdown
page has no line numbers and smaller headings (`Paper.Small`).

Agents and Editor change as one movement of 12 px. Only the view that comes is drawn, whole, from the first frame.
What stands in a view leaves at once (`leaving_at_once`): a row that faded out would lie over the text of the other view.
The band of the sidebar's selection follows a `Stride`, told by every key and press before anything else hears of it.

After something the person did, moving frames follow the display for 0.7 s. Otherwise they come every 16 ms.

## Becoming new

A window whose core speaks a later contract executes the installed program in its own place. `SavedPlace` goes along as
words after `--return`: view, size, sidebar, space, tab, folder of the editor, lines scrolled back, file, first line and caret. Words that a
version does not know are skipped. Text needs no word: the core holds it, saved or not.

The last picture stays while this happens. When the new program is not installed yet, or cannot be executed, the
window says so in one sentence and tries again every 2 s.

A newer program put on disk by any means is offered. The window looks at its own file every 5 s, on a wake it has anyway.
A file that differs from the running one in device, inode, length or time is looked at again a second later. When it is the
same twice and may be executed, `UpdateWatch` runs it once with `--rehearse`: it draws one frame unseen and ends.

| The rehearsal | The window |
|---|---|
| Ends well | Shows the card "Update ready", and "Update now" in the three dots for as long as it is so |
| Fails, or takes more than 10 s | Says so once, and does not try that file again |

A version that the core has fetched is offered by the same card, with what is new. Its click asks the core to put the programs
in place, and the window goes on by itself once its own was tried. If that fails, the window has the core bring the former
programs back. The window that returns as the new version says so once.

Nothing happens until the person asks. Then the window waits up to 2 s for the core to confirm what was typed, looks at the
file once more and executes it. A refusal at any point leaves the running window and is told by a card.

Besides the words above, the view of a Markdown file and its place, the last file over the terminal and the scroll of the
sidebar go along. The width of the sidebar is a setting. The usage, the settings, dialogs, the list of the breadcrumb,
a search, Vim registers and marks do not return.

A lost core is spoken of only after a second. What is typed in the meantime is kept and sent when it returns.

## Scrolling

Every scrolling place is moved by one momentum (`gui/scrolling`), which the window feeds and asks once a
frame. A flick on the touchpad glides on and slows down; it ends at the edge, on a key, a click, a moved
pointer or a gesture the other way, and a second flick the same way adds to it. A notch of a wheel takes
a short smooth step. "Scroll inertia" turns the glide off, reduced motion turns both off.

The Wayland host tells neither the touchpad from the wheel nor the lifting of the fingers. A first turn
of whole notches is taken for a wheel, and 30 ms of silence for the release.

The scrollback of a terminal moves by pixels too. The pane of Blood draws whole rows, so between two rows
a second pane draws the same page and the row above it, moved by the remainder and cut at the edges of
the grid (`gui/terminal/between_rows.blood`). The first pane then draws no text, only the scrollbar, so
the text is drawn once. After 90 ms of rest the page settles on the nearest whole row, but never while a
button is held, so a selection stays under the pointer. While the history is searched it moves by whole rows. A program that
takes the mouse or uses the whole screen gets notches: one that takes the mouse at most one a frame.

## Questions

Every question about deleting, closing or ending something follows one rule, kept by the shell (`question.blood`):

| | |
|---|---|
| Focus | On the answer that goes ahead, visibly, as soon as the question shows. With unsaved text, that is saving |
| Enter | Goes ahead. A key still held from before never answers; it counts after its release |
| Escape, a press outside | Cancels |
| Tab, arrows | Reach the other answers. The focus stays among them |
| Afterwards | The focus returns to where it was |

A new question joins `State.question` and `State.answers`, and is drawn with `gui.parts.confirmation`. The answer that
goes ahead comes last. A new question needs a test in `question_tests.blood`, which goes through the real keys.

## Notifications

What the window has to say by itself is a card at the bottom right (`gui.notifications`). The newest is whole, two more
show an edge, the rest are counted. The pointer or the keyboard focus on them spreads them all. They cover what lies
under them, never move it, and never take the keyboard. Dialogs stay above them.

A `Card` cannot be built without a `Click`: a message with nowhere to go is no card. `Kind` gives the icon, the colour
and the time. There is no kind for usage, limits, processor, memory, disk or temperature, and none may be added.

| Importance | Stays | Kinds |
|---|---|---|
| Brief | 2 s | copied |
| Quiet | 4 s | committed, picture saved elsewhere |
| News | 8 s | agent finished, updated, a version is out, nothing pasted, link not found or refused, font missing, theme unreadable, something refused |
| Needs you | 20 s | agent waiting, conflict, typing lost, core back, older version |
| Standing | until used or put away | update ready |
| Failure | 30 s | not updated, not copied, not saved, file unreachable, settings unreadable, terminals lost |

The bar shows the time left. Time stands still while the stack is spread or the window has no focus. The bar is drawn again
only when it has moved about a pixel, at most every 24 ms. Without a card nothing is drawn.
A card that stands has no bar. While it is there the stack keeps clear of the line the person types in: when the cursor is in the
lower half of the terminal, the cards are lifted above it and the four rows before it. They move only when they are in the way.
The same thing said twice is one card, which stays in place and starts its time again. News of an agent leaves when its tab is seen, works again or closes.

| Message | Where | A click |
|---|---|---|
| An agent waits or finished, its tab not on screen, the window focused | card | its tab |
| The same while the window has no focus | `notify-send` only | its tab |
| The same in the tab on screen | nothing | |
| A file was not saved, cannot be reached, or differs from the disk out of sight | card | the file |
| A conflict in the file on screen | above its text | |
| A file was saved | its mark goes away | |
| Settings unreadable, theme unreadable, font missing | card | settings |
| A setting was refused | under its line | |
| Commit made or refused, changes not shown | card | the changes |
| The tree refused something | card | the files |
| A file was moved to the trash | nothing: the person confirmed it, and it cannot be undone here | |
| A link names no file | card | file search |
| An address that is neither web nor mail | card | copies the address |
| Nothing could be pasted | card | where it was meant to go |
| The clipboard is empty | nothing | |
| The person copied from a terminal, by the shortcut or by selecting | card once the clipboard was written, or that it failed | the tab |
| A program wrote the clipboard, or only blanks were copied | nothing | |
| Typing was lost or may not have arrived | card | the tab |
| The connection broke before an answer | card | where it was asked |
| Terminals lost, older holder, older core | card | the spaces |
| A newer window is ready | card | becomes it |
| The new window cannot start, or typing was not confirmed | card | copies the reason |
| The core does not answer, reconnecting, sending the last typing before closing, answers to a jump | line at the bottom | |
| Usage or the state of the machine unreadable or too large | their own place | |

## Opening it twice

The window holds `window.sock` beside the socket of the core, or `window-HOST.sock` for a core on another machine. A second `vlad` finds it held, rings it, hands
it its path and ends. The window that is open asks the core for that path and Hyprland for the focus.

Only what this window asked for moves it. A file or folder another program opens joins the list and nothing else.

## Closing

The window waits up to two seconds for the core to confirm what was typed, then asks. Input to a terminal that was
on its way when the core restarted is never sent again; a card says it may not have arrived.

## What a program in a terminal may do

It may write the clipboard while its tab is on screen in the focused window, unless `terminal.programs_may_copy` is
off. It can never read it. A web or mail address opens outside, in a terminal as in a Markdown page. No other address does.

While Ctrl is held, the link under the pointer is underlined and a click opens it, also in a program that uses the
mouse. A named link, a plain address, a `file://` address and a path count as links. A path opens in Vlad, at its
line when the output gives one. A path that is not full starts from the folder the program told, else from the folder
of the space. Before a path is underlined the core is asked whether it exists (`LookAtPath`). A `file://` address that names
another machine than that of the core is refused. A path without a line number
that is broken over two rows is not found.

## Starting

`vlad` starts `vlad-window` as a process apart and returns when the first frame is on screen. A window that ends
before that has its message and kind of failure told by `vlad`. See [two programs](specs/01-architecture.md#two-programs).

The window never waits for the core. `CoreStarter` runs `vlad core start` and only looks whether it ended; the
window draws "Starting" meanwhile and shows what a failed start said.

## The desktop

`Desktop` is the way out: addresses, the bell, font files and the theme file. The system tells the window when a file moves in
Omarchy's folder `current` (`folder_watch.blood`), so a new theme is seen at once; it is also read once a second, for a folder
that cannot be watched. On a notice only a readable theme counts, for the file may be missing between two moves.
`Repainting` then blends from the colours on screen to `goal_theme`. Only colours change on the way; the text is laid out
again once, at the end.

The built-in themes are data in `packages/themes`: a new one is one new entry. The window, the terminal app, `vlad config`
and the gallery in Settings read them from there, and one test holds every theme to the same contrast. In the gallery the
pointer or the arrows try a theme on the whole window (`Preferences.trying`), Enter or a click keeps it and Escape goes back.
Programs in terminals hear of the new colours only when it is kept.

`desktop_motion` asks the portal (`org.freedesktop.portal.Settings`) over the session bus whether the person wants less motion, and
hears when that changes. `reduced-motion` or animations that are turned off mean Reduced. The window waits on its descriptor
and never on an answer. `session_bus` is the small client that it shares with `folder_picker`.

A font never keeps the window from opening. `gui.fonts.Faces` tries the family that was asked for, then its nearest
weight, then the face already in use, then the generic family, then any sans-serif. A card names the family that is
missing. Only a machine where no face opens is refused.

`Errands` holds the programs whose answer the window awaits. They are read without waiting, every 10 ms while
the clipboard is read and four times a second while a notification stays open. No frame is drawn for that.

| Errand | Program |
|---|---|
| A picture on the clipboard: first the kinds offered, then the best one | `wl-paste` |
| A notification; opening it shows its tab, at most three open for one tab | `notify-send` |

### On macOS

Everything above has a second form, chosen when compiling: `DesktopOnMac` in `packages/window/desktop_on_mac.blood`, `FolderPicker.Panel` and
`DesktopMotion.Workspace`. They call AppKit through the package `mac_desktop`.

| What | On Linux | On macOS |
|---|---|---|
| Theme that is followed | Omarchy's colours | Light and dark of the system, each with a theme of your choice |
| Addresses, bell | `xdg-open`, `pw-play` | `open`, `afplay` |
| Picture on the clipboard, notifications | Programs, as errands | Asked in the process, answered at once |
| Folders | The portal | The panel of the system, which does not hold the window up |
| Less motion | The portal | Accessibility settings |
| Fonts | Fontconfig | Core Text |

The system draws its three window controls into the window. `gui.tokens.title_strip` keeps a strip of 28 points free for them;
on Linux it is nothing.

Keys come with Control and Cmd told apart. `mac_keys.blood` leaves every Ctrl shortcut on Control and adds the habits of a Mac on
Cmd: C, V, X, A, Z, S, F, T, W, comma, plus, minus and 0. Cmd+1 to 9 selects a tab, because Option and a digit writes a character. A program in a terminal gets every Control key Vlad does not
use. Cmd+Q closes the window; the sessions go on. A key a person chose wins over a habit.
Dead keys, Option characters and input methods reach a program only while macOS knows where text is typed. `composing.blood` tells it,
each turn: the cursor of the terminal, of the page or of the wall, whichever has the keyboard. A field tells it by itself. Linux is told nothing.

Links open with Cmd and a click as well, because Ctrl and a click are the second button of a Mac.

A Mac tells its temperature to no ordinary program, so that meter is left out and the others close up.

## Pictures

Pasting takes text first. Without text, the picture goes to the core: into a terminal it is saved and its path
is pasted; into a Markdown page it is saved in the picture folder and written as a picture. The target is the
one that had the keyboard when the paste was asked. The limit is one message to the core, 24 MiB.

The pictures of a page are read by the core too, so they show for a core on another machine.

## Text size and density

`gui.tokens.Measure` turns the two settings into every row height, line height and font size of the interface.
It travels inside the theme, so a view never sees a raw size.

## The editor

`gui.app.editor.Page` joins one document of the client, its `gui.text.Surface` and, when chosen, its Vim keys.
One Vim key press is sent as one change. The core is told where a step to undo begins and ends, so a whole
insertion is undone at once. Leaving the file in the middle of an insertion ends its step.
What belongs to the person (registers, macros, the last search and the last change) is a `vim.Recollection`: it is
taken from the file being left and given to the next. Marks, undo and the selection stay with their file.

Long lines of Markdown source wrap at the edge and code does not, until `editor.wrap` says otherwise. The arrow
keys, the caret and the scrolling go by the rows seen; a line number stands at the first row of its line.

A Markdown file also has a `gui.markdown.Page`. The view of each file is remembered while the window is open:
the page, the source, or both, where each follows the scrolling of the other. The text of the client is the
only truth; a change made on one side reaches the other as the same replacements. The keyboard belongs to the
side that was used last, and the shortcuts go there. The page asks the window for what it cannot do itself: to
follow a link, to read a picture beside the file, to read the rest of a long file in the next frame.
