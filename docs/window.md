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

The sidebar takes the keyboard when it is used and gives it back with Escape. While a shortcut is being
recorded on the settings page, every key belongs to the recorder.

## Pages

The usage and the settings take the place of the terminal or the file, and leave with the key that opened
them. The machine and the usage are followed only while something on screen shows them.

## Opening it twice

The window holds `window.sock` beside the socket of the core, or `window-HOST.sock` for a core on another machine. A second `vlad` finds it held, rings it, passes
its path to the core and ends. The window that is open then asks Hyprland to focus it.

## The desktop

`Desktop` is the only way out: notifications, addresses, the bell, font files and the theme file, which is
read once a second.

## The editor

`gui.app.editor.Page` joins one document of the client, its `gui.text.Surface` and, when chosen, its Vim keys.
One Vim key press is sent as one change. The core is told where a step to undo begins and ends, so a whole
insertion is undone at once. Leaving the file in the middle of an insertion ends its step.

A Markdown file also has a `gui.markdown.Page`. The view of each file is remembered while the window is open:
the page, the source, or both, where each follows the scrolling of the other. The text of the client is the
only truth; a change made on one side reaches the other as the same replacements. The keyboard belongs to the
side that was used last, and the shortcuts go there. The page asks the window for what it cannot do itself: to
follow a link, to read a picture beside the file, to read the rest of a long file in the next frame.
