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

`State.update` touches no window, file or process, so its rules are tested with `client.MemoryCore`.
Views are functions of the state. The core's descriptor wakes the same wait as the keyboard.

Output of a program may arrive faster than it can be drawn. After a frame caused only by output, the loop
rests three times as long as that frame took, and keeps reading. A key is always drawn at once.

## What is followed

Only what is on screen: the terminal of the selected tab, or the shown document with the files and
changes of its space. A hidden terminal is replayed when it returns.

## Keys

A shortcut is looked up once, in `routing.blood`, by where the keyboard is: a terminal, a text or the
rest of the window. Shortcuts of the text itself go to `gui.text`. While Vim keys are on and the text
has the focus, Vim is asked before the shortcuts it shares, such as Ctrl+W.

## The desktop

`Desktop` is the only way out: notifications, addresses, the bell, font files and the theme file, which is
read once a second.

## The editor

`gui.app.editor.Page` joins one document of the client, its `gui.text.Surface` and, when chosen, its Vim keys.
One Vim key press is sent as one change, so undoing it takes one step. Grouping a whole insertion into one
step needs an action that the contract does not have yet.
