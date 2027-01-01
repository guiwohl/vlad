# Terminal app

`vlad tui` is the same product for a terminal, including through an ordinary SSH session.

- The same organisation, status, shortcuts, settings and files, because they live in the core.
- Agents run in panes. Everything hangs from one prefix, `Ctrl+B`, with the keys of tmux where the thing exists.
- One list holds every key with its group and meaning. The panel after the prefix, the help and the behaviour come from it,
  so a key that works is always shown.
- Everything can be done by keys alone and by the mouse alone.
- There is no bar of tabs and no permanent status bar. The sidebar stands beside the terminal while the terminal
  keeps 55 columns, below that it lies over it, and below 64 columns the list and the terminal take turns. Where the
  sidebar has no room, one line below the terminal tells the way to it; it is the one exception, and it can be hidden.
- Markdown is rendered for reading and edited as source. Pictures appear where the terminal supports them.
- It degrades on purpose: 256 colours, 16 colours, no colour, plain characters instead of icons, no mouse and 80 columns stay usable.

A core that hangs is told within four seconds of typing, at the top right, and what was typed arrives when it answers
again ([how](02-contract.md#a-core-that-stops-answering)).

At rest it writes nothing. Only a working agent moves, and only while it is in sight.

GUI and TUI may be open together. Content is the same in both; each chooses its own tab. A terminal shown by both has the size of the one that came to it, typed or clicked in it last; when that one
leaves, the other gives its own.

`vlad tui` does not open inside a terminal of Vlad (`VLAD_TERMINAL` is set there), unless it shows another machine.
