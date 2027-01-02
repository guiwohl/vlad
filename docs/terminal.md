# The terminal interface

`vlad tui` is the same product inside a terminal: the same core, spaces, tabs, files, usage and settings as the
window, at the same time as it if wanted. It works over `ssh`, inside tmux, from 80 columns by 24 lines, and on a
[phone](#on-a-phone). It uses the theme of Vlad where the terminal has the colours, those of the terminal otherwise,
and never tells anything by colour alone. A theme chosen by name paints the whole screen, with what programs write in it;
Dark, Light and Follow Omarchy leave the ground of the terminal as it is.

There is no bar of tabs. The sidebar is the way around, and the terminal has the rest of the screen.

## Keys

Every key goes to the program in the tab, except the prefix, Ctrl+B (`keys.prefix`), and Ctrl+Space
(`keys.sessions`). After the prefix a panel at the foot shows everything that works there, unless the next key comes
within 300 ms (`terminal_app.key_panel_after`). A name with `+` is a group: its key shows what is in it, Backspace goes
up and Escape closes. What cannot be done now is quiet. The prefix pressed twice reaches the program.

| After the prefix | Does |
|---|---|
| `c` `C` | Opens a terminal, or Claude, at once |
| `n` `p` `1`-`9` `Tab` | Next, previous and numbered tab; the last session |
| `o` | The next agent that needs you |
| `,` `x` | Renames, closes the tab |
| `j` `k` `J` `K` | Goes to the session below or above; moves the tab. These repeat without the prefix for a moment |
| `[` `]` `y` `/` | Scrolls and selects as Vim does, pastes, copies the selection, searches the history |
| `w` `l` `b` `H` `L` | Into the sidebar, back to the terminal, hides the sidebar, makes it narrower or wider |
| `-` `_` | Folds the space, or all of them |
| `N` `W` `D` | New space, renames it, deletes it |
| `e` `u` `s` | Files or agents, usage, settings |
| `d` | Leaves; programs and agents keep running |
| `?` | Every key, with a search |
| `g` | The letters of the sessions |
| `a` `t` `S` `F` `f` `E` `m` `r` `v` | Groups: agent, tab, space, folder, file, edit file, machines, resize sidebar, look |

The prefix may be a single character, such as `=`. Where you write (a file, a name, a search, a setting) it stays that
character and Ctrl+B leads. Pasted text is never read as the prefix. When a paste does not say that it is one, four or
more characters that arrive together count as text.

A question before something is deleted, closed or ended has that answer in focus: Enter goes ahead, Escape
cancels, Tab and the arrows reach the others. For unsaved text the one in focus saves. The key that opened the
question does not answer it while it is held.

In a file the shortcuts of the settings work directly, among them Ctrl+S, Ctrl+F, Ctrl+H, Ctrl+/, Alt+Up and, in
Markdown, Ctrl+K. Ctrl+B leads there too, so bold is `Ctrl+B E f b`. Many terminals cannot tell some of them apart, such as Ctrl+I from Tab, Ctrl+H from Backspace or
Ctrl+Enter from Enter: use the prefix there.

With `editor.vim` on, Vim is asked before the shortcuts it shares, such as Ctrl+W, and Escape belongs to Vim.
The last line shows the mode, the command being typed and why a command was refused. Matches of a search are
underlined until `:noh`. What was yanked, recorded, searched and last changed goes along to the next file; marks and
undo stay with theirs.

## Sidebar

A space and a folder fold with `-`, with the arrows in the list, or by a click on their arrow; a machine folds the same
way. A folded one tells the strongest state inside it. The edge is dragged with the mouse. Width, side, sections and
whether it is there are settings of `vlad tui` alone. The sidebar stands beside the terminal as long as the
terminal keeps 55 columns, and becomes narrower before it gives way; with its usual width that is from 84 columns.

With less room it lies over the terminal when you call it (`w`) and leaves after a choice. One line at the foot then says
where you are, how many agents need you and the way to the list; a click on it opens the list, and
`terminal_app.place_line` turns it off. A sidebar you hid with `b` stays hidden without that line, and a mark at the top
right counts the agents that need you.

## Icons

Each session has a mark: a turning one while its agent works, others for an agent that needs you, one that has finished
unseen and one at rest, and for a plain terminal. `terminal_app.icons` chooses Nerd Font icons or plain characters.
Auto takes the icons in Ghostty, kitty and WezTerm and where a Nerd Font is installed, but not over `ssh`.
`terminal_app.motion` stops the turning, and so does reduced motion.

## On a phone

Below 64 columns (`terminal_app.phone_view`) one thing has the whole screen: the list of sessions, or a terminal.

- It opens on the list. Arrows and Enter choose, `1`-`9` go to the numbered sessions, and every key of the table above
  works there without the prefix.
- In a terminal the prefix brings the list back at once. Escape returns.
- The line below the terminal says where you are, how many agents need you and the key for the list.
  `terminal_app.place_line` hides it.
- Nothing needs Alt. What sits on a sign also has a letter or an arrow.

A terminal shown in two places has the size of the place that came to it, typed or clicked in it last. Going back to a
window takes its size back too. When a phone leaves, or its app is closed, the other gets its own size at once.

## Going to a session

Ctrl+Space, or the prefix and `g`, shows the letter of every session: press the letter to go there. Ctrl+Space twice
reaches the program once. When nothing follows for a second, a panel says what else can be pressed.

`vlad tui` opens again on the session of this machine that was left last.

## Several machines

With more than one machine in [the list](commands.md) each has a heading in the list, with its spaces below, how it stands
and how many agents wait there. News and questions name the machine when it is another one. What is typed goes
only to the terminal shown, and what waits for another machine is asked when that one is shown again.

| Key | Does |
|---|---|
| Prefix `m` `a` | Adds a machine; the arrows walk through the aliases of `~/.ssh/config`, which is only read |
| Prefix `m` `n`, `m` `p` | Shows only the next or the previous machine |
| Prefix `m` `1`-`9` | Shows only that machine, in the order of the list; the first line of the list leads back |
| Prefix `m` `0` | Shows all machines |
| Prefix `m` `-` | Folds the machine |
| Enter on a heading | Its menu: trust the key, install, try again, connect, rename, pause, update, take off the list |

The letter of a session on another machine begins with the number of that machine, such as `2a`. A machine that is away
keeps its last known spaces, without colours of work. What is typed or asked of it is refused at once, never sent later.
Leaving does not wait for it, but asks first when a file there has unsaved changes.

## Mouse and clipboard

Everything drawn as a row, a button or a key can be clicked. A right click opens the menu, the wheel scrolls what is under
it, and a click beside a panel closes it. `terminal_app.mouse` leaves the mouse to the outer terminal.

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

