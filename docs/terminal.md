# The terminal interface

`vlad tui` is the same product inside a terminal: the same core, spaces, tabs, files, usage and settings as the
window, at the same time as it if wanted. It works over `ssh`, inside tmux and from 80 columns by 24 lines.
It uses the 16 colours of the terminal, and never tells anything by colour alone.

## Keys

Every key goes to the program in the tab, except the prefix, Ctrl+Space (`keys.prefix`). After the prefix the
foot shows every shortcut that works there, each by its letter: `Ctrl+Space T` opens a terminal.
The prefix pressed twice reaches the program.

| After the prefix | Does |
|---|---|
| `T` `R` `W` `Tab` `1`-`9` | Opens, renames, closes and selects tabs |
| `Q` | Switches between Agents and Editor |
| `S` | Moves the keyboard to the list: arrows, Enter, Space for its menu, Escape to return |
| `U` `,` | Usage and settings |
| `C` `F` | Copies the selection of a terminal; searches its history |
| `D` | Leaves; programs and agents keep running |

A question before something is deleted, closed or ended has that answer in focus: Enter goes ahead, Escape
cancels, Tab and the arrows reach the others. For unsaved text the one in focus saves. The key that opened the
question does not answer it while it is held.

In a file the shortcuts of the settings work directly, among them Ctrl+S, Ctrl+F, Ctrl+H, Ctrl+/, Alt+Up and, in
Markdown, Ctrl+B. Many terminals cannot tell some of them apart, such as Ctrl+I from Tab, Ctrl+H from Backspace or
Ctrl+Enter from Enter: use the prefix there.

With `editor.vim` on, Vim is asked before the shortcuts it shares, such as Ctrl+W, and Escape belongs to Vim.
The last line shows the mode, the command being typed and why a command was refused. Matches of a search are
underlined until `:noh`. What was yanked, recorded, searched and last changed goes along to the next file; marks and
undo stay with theirs.

## Going to a session

Ctrl+B (`keys.jump`) shows the letter of every session: press the letter to go there. Twice it reaches the program once.
When nothing follows for a second, a panel at the foot says what else can be pressed. In Markdown Ctrl+B stays Bold.

## Several machines

With more than one machine in [the list](commands.md) each has a heading in the list, with its spaces below, how it stands
and how many agents wait there. The header, news and questions name the machine when it is another one. What is typed goes
only to the terminal shown, and what waits for another machine is asked when that one is shown again.

| Key | Does |
|---|---|
| Prefix `N` | Adds a machine; the arrows walk through the aliases of `~/.ssh/config`, which is only read |
| Prefix `Shift+Down` `Shift+Up` | Shows only the next or the previous machine |
| Prefix `Alt+1`-`Alt+9` | Shows only that machine, in the order of the list; the first line of the list leads back |
| Prefix `0` | Shows all machines |
| Enter on a heading | Its menu: trust the key, install, try again, connect, rename, pause, update, take off the list |

The letter of a session on another machine begins with the number of that machine, such as `2a`. A machine that is away
keeps its last known spaces, without colours of work. What is typed or asked of it is refused at once, never sent later.
Leaving does not wait for it, but asks first when a file there has unsaved changes.

## Mouse and clipboard

Dragging selects text in a terminal or a rendered page. Shift does so in a program that uses the mouse itself.
Copied text is handed to the terminal (OSC 52), so it arrives on the machine in front of the person, also over
`ssh`. tmux passes it on only with `set -g set-clipboard on` or `set -g allow-passthrough on`.

A program in the tab in use may write the clipboard the same way (OSC 52), unless `terminal.programs_may_copy` is off.
It is refused while its tab is hidden or the terminal around `vlad tui` has lost the focus, and it can never read it.

## Icons and colours of folders

The menu of a folder chooses both. The list shows the colour on the mark before the name; the icon is chosen by name
and seen in the window. A space has neither: in the window its name gives it an avatar, here its name is enough.

## Leaving

Vlad first waits up to two seconds for the core to confirm what was typed or asked for, and asks when it does not.

The terminal gets back its screen, cursor and modes on exit, and also when vlad itself fails.

## Left to the window

Folding of code, and the source beside its page.

## Pictures

At its start vlad asks the outer terminal, with the Kitty protocol, whether it draws pictures. When it says yes,
and shows true colours, the pictures of a program are sent to it once and hung in the cells of the pane, so they
scroll, are covered and are cut together with the text. They are removed when the program removes them, when
another tab is shown and when vlad leaves.

`[picture]` stands in their place in tmux and screen, in terminals that do not answer, in WezTerm, Konsole and
iTerm2, which do not hang pictures in cells, and for a picture of which the program shows only a part.

