# Settings

One catalogue describes every setting: key, type, default, limits, section, title and explanation. The
GUI page, the TUI page, `vlad config` and the reference document are produced from it. Adding a setting
is one entry, and all three interfaces have it.

```
vlad config list [section]      vlad config get terminal.font_size
vlad config set terminal.font_size 15      vlad config reset terminal.font_size
vlad config edit                vlad config path
```

- Stored in `~/.config/vlad/config.toml`. Only values that differ from the default are written.
- Comments and unknown keys in the file survive a change made by any interface.
- Edits to the file apply live. An invalid value keeps the last valid one and says where the error is.
- The core is the only writer.

## Sections

| Section | Examples |
|---|---|
| Appearance | theme (one of the built-in ones; follows Omarchy by default on Linux and light and dark of the system on macOS and Windows, with one theme for each), interface font and size, density, motion (follows the desktop by default), scale |
| Terminal | font, size, line height, cursor, history, scroll speed, copy on select, bell |
| Agents | commands started for each agent, notifications, when a finished agent counts as seen |
| Sidebar | width, side, which sections appear and in what order |
| Meters | which meters, refresh interval, warning levels |
| Usage | providers, refresh interval, warning levels |
| Editor | font, size, line numbers, wrap, tab width, save policy, vim |
| Markdown | reading width, text size, live preview, source, split |
| Files | hidden files, ignored files, sort order |
| Keys | every shortcut |
| Terminal app | prefix, key of the letters, wait of the key panel, icons, colours, motion, sidebar, phone view, mouse |

Icons of the window are not a setting. They are replaced in code, in one package. The terminal app has a choice between
Nerd Font icons and plain characters, because it cannot bring a font.

A setting that was taken away is passed over in the file without a complaint.
