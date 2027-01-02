# Settings reference

Produced from the settings catalogue; do not edit by hand.

Settings live in `~/.config/vlad/config.toml`. Only values that differ from the default are written there.

## Appearance

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `appearance.theme` | Theme | Linux only: `omarchy`<br>macOS and Windows: `system` | Linux only: one of omarchy, dark, blood, bordeaux, phosphor, steel, moss, deep-sea, tokyo-night, tokyo-night-storm, tokyo-night-moon, catppuccin-mocha, catppuccin-macchiato, catppuccin-frappe, gruvbox-dark, nord, rose-pine, rose-pine-moon, everforest-dark, kanagawa-wave, kanagawa-dragon, dracula, one-dark, solarized-dark, ayu-dark, ayu-mirage, github-dark, night-owl, monokai, flexoki-dark, vesper, poimandres, oxocarbon, matte-black, sinatra, light, paper, porcelain, petal, lichen, sand, ink, tokyo-night-day, catppuccin-latte, gruvbox-light, rose-pine-dawn, everforest-light, kanagawa-lotus, one-light, solarized-light, ayu-light, github-light, flexoki-light<br>macOS and Windows: one of system, dark, blood, bordeaux, phosphor, steel, moss, deep-sea, tokyo-night, tokyo-night-storm, tokyo-night-moon, catppuccin-mocha, catppuccin-macchiato, catppuccin-frappe, gruvbox-dark, nord, rose-pine, rose-pine-moon, everforest-dark, kanagawa-wave, kanagawa-dragon, dracula, one-dark, solarized-dark, ayu-dark, ayu-mirage, github-dark, night-owl, monokai, flexoki-dark, vesper, poimandres, oxocarbon, matte-black, sinatra, light, paper, porcelain, petal, lichen, sand, ink, tokyo-night-day, catppuccin-latte, gruvbox-light, rose-pine-dawn, everforest-light, kanagawa-lotus, one-light, solarized-light, ayu-light, github-light, flexoki-light | Linux only: Which colours Vlad uses. Omarchy follows the desktop theme and changes with it.<br>macOS only: Which colours Vlad uses. Follow system is light or dark as macOS is, and changes with it.<br>Windows only: Which colours Vlad uses. Follow Windows is light or dark as Windows is, and changes with it. |
| `appearance.dark_theme` | Dark theme | `dark` | one of dark, blood, bordeaux, phosphor, steel, moss, deep-sea, tokyo-night, tokyo-night-storm, tokyo-night-moon, catppuccin-mocha, catppuccin-macchiato, catppuccin-frappe, gruvbox-dark, nord, rose-pine, rose-pine-moon, everforest-dark, kanagawa-wave, kanagawa-dragon, dracula, one-dark, solarized-dark, ayu-dark, ayu-mirage, github-dark, night-owl, monokai, flexoki-dark, vesper, poimandres, oxocarbon, matte-black, sinatra | The theme while Vlad follows a system that is dark. |
| `appearance.light_theme` | Light theme | `light` | one of light, paper, porcelain, petal, lichen, sand, ink, tokyo-night-day, catppuccin-latte, gruvbox-light, rose-pine-dawn, everforest-light, kanagawa-lotus, one-light, solarized-light, ayu-light, github-light, flexoki-light | The theme while Vlad follows a system that is light. |
| `appearance.accent_source` | Accent colour | `theme` | one of theme, custom | Whether the accent comes from the theme or is the custom accent. |
| `appearance.custom_accent` | Custom accent | `#7aa2f7` | a colour written as #rrggbb | The accent used when the accent colour is set to custom. |
| `appearance.interface_font` | Interface font | `sans-serif` | the name of a font family | The font of menus, tabs and the sidebar. |
| `appearance.interface_font_size` | Text size | `13` | a whole number from 9 to 24 | The size of text in menus, tabs and the sidebar, in points. |
| `appearance.density` | Density | `comfortable` | one of compact, comfortable, spacious | How much room rows and tabs take. |
| `appearance.space_avatars` | Space avatars | `bots` | one of bots, creatures, cuts, petals, tiles, pills, gems, folds, crests, horizons | The family of drawings that marks each space. The name of a space decides its drawing and its colour. |
| `appearance.scale` | Scale | `1.0` | a number from 0.75 to 1.6 in steps of 0.05 | Enlarges or shrinks everything, on top of the display scale. |
| `appearance.motion` | Motion | `desktop` | one of desktop, full, reduced | How much the interface animates. Reduced keeps only what carries meaning. |
| `appearance.scroll_inertia` | Scroll inertia | `true` | true or false | A flick on the touchpad keeps scrolling and slows down by itself. Reduced motion turns it off too. |
| `appearance.opens_on` | Opens on | `session` | one of session, crypt | What the window shows when it opens: one session, or the Crypt with all of them. Turning the Crypt on or off sets it. |

## Terminal

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `terminal.font` | Font | `monospace` | the name of a font family | The font of every terminal. |
| `terminal.font_size` | Text size | `13` | a whole number from 6 to 72 | The size of terminal text, in points. |
| `terminal.line_height` | Line height | `1.2` | a number from 1.0 to 2.0 in steps of 0.05 | The height of a line as a multiple of the text size. |
| `terminal.padding_x` | Horizontal padding | `16` | a whole number from 0 to 64 | The empty space to the left and right of the text of a terminal, in pixels. |
| `terminal.padding_y` | Vertical padding | `8` | a whole number from 0 to 64 | The empty space above and below the text of a terminal, in pixels. |
| `terminal.cursor_shape` | Cursor shape | `block` | one of block, bar, underline | How the cursor looks unless a program asks for another. |
| `terminal.cursor_blink` | Blinking cursor | `true` | true or false | Whether the cursor blinks while the terminal has focus. |
| `terminal.history_lines` | History | `10000` | a whole number from 0 to 200000 in steps of 1000 | How many lines each terminal keeps above the screen. |
| `terminal.scroll_speed` | Scroll speed | `3` | a whole number from 1 to 20 | How many lines one notch of the wheel moves. A touchpad scrolls faster or slower with it. |
| `terminal.copy_on_select` | Copy on select | `false` | true or false | Puts selected text on the clipboard without a shortcut. |
| `terminal.programs_may_copy` | Programs may copy | `true` | true or false | Programs in a terminal may write the clipboard. They can never read it. |
| `terminal.shell` | Shell | empty | text of at most 1024 bytes | What a new terminal runs. Empty uses your login shell. |
| `terminal.bell` | Bell | `none` | one of none, visual, sound | What happens when a program rings the bell. |
| `terminal.notifications` | Program notifications | `true` | true or false | Shows on the desktop what a program notifies while the window is not in front. Its tab is marked either way. |

## Agents

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `agents.claude_command` | Claude command | `claude` | a list of texts, at least 1 | The program and arguments that start Claude. |
| `agents.codex_command` | Codex command | `codex` | a list of texts, at least 1 | The program and arguments that start Codex. |
| `agents.screen` | Agent screen | `false` | true or false | Lets Vlad follow the conversation of each Claude started from now on, to show it in a screen of its own. |
| `agents.text_size` | Conversation text size | `15` | a whole number from 10 to 32 | The size of the text in the conversation with an agent, in points. |
| `agents.notify_waiting` | Notify when waiting | `true` | true or false | Sends a desktop notification when an agent needs an answer or a permission. |
| `agents.notify_finished` | Notify when finished | `true` | true or false | Sends a desktop notification when an agent finishes. |
| `agents.notification_sound` | Notification sound | `false` | true or false | Plays a sound with agent notifications. |
| `agents.seen_when` | Finished counts as seen | `viewed` | one of viewed, typed | When a finished agent stops being marked as unseen. |
| `agents.seen_after` | Seen delay | `1s` | a time from 0ms to 1m, written like 500ms, 2s, 5m or 1h | How long a finished agent has to be on screen before it counts as seen. |
| `agents.confirm_close` | Ask before closing | `working` | one of working, always, never | When closing a tab asks first. |

## Sidebar

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `sidebar.side` | Side | `left` | one of left, right | Which side of the window the sidebar is on. |
| `sidebar.width` | Width | `260` | a whole number from 160 to 600 in steps of 10 | The width of the sidebar, in pixels. |
| `sidebar.sections` | Sections | `meters, usage, spaces, files` | a list of distinct names among meters, usage, spaces, files | Which parts the sidebar shows, from top to bottom. |
| `sidebar.items` | Items | `lines` | one of lines, cards | How spaces, agents and terminals look in the sidebar of the window. |

## Meters

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `meters.shown` | Meters | `processor, graphics, memory, temperature, disk` | a list of distinct names among processor, graphics, memory, temperature, disk | Which meters appear, in order. |
| `meters.refresh_interval` | Refresh interval | `2s` | a time from 500ms to 1m, written like 500ms, 2s, 5m or 1h | How often the meters are read. |
| `meters.warning_level` | Warning level | `75` | a whole number from 1 to 100 | The percentage from which a meter is marked as high. |
| `meters.critical_level` | Critical level | `90` | a whole number from 1 to 100 | The percentage from which a meter is marked as critical. |
| `meters.temperature_warning` | Temperature warning | `85` | a whole number from 40 to 110 | The temperature in degrees Celsius from which it is marked as high. |

## Usage

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `usage.providers` | Providers | `claude, codex` | a list of distinct names among claude, codex | Whose limits are shown, in order. |
| `usage.refresh_interval` | Refresh interval | `5m` | a time from 30s to 1h, written like 500ms, 2s, 5m or 1h | How often the limits are asked for. |
| `usage.warning_level` | Warning level | `75` | a whole number from 1 to 100 | The percentage of a limit used from which it is marked as high. |
| `usage.critical_level` | Critical level | `90` | a whole number from 1 to 100 | The percentage of a limit used from which it is marked as critical. |
| `usage.rest_from` | Rest from | `0` | a whole number from 0 to 24 | The hour at which you stop working; the pace of a week does not count your hours of rest. |
| `usage.rest_until` | Rest until | `8` | a whole number from 0 to 24 | The hour at which you start working again; the same hour as the start means that you never rest. |

## Editor

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `editor.font` | Font | `monospace` | the name of a font family | The font of source code. |
| `editor.font_size` | Text size | `13` | a whole number from 6 to 72 | The size of editor text, in points. |
| `editor.line_numbers` | Line numbers | `absolute` | one of off, absolute, relative | How lines are numbered. |
| `editor.highlight_current_line` | Highlight current line | `true` | true or false | Marks the line the cursor is on. |
| `editor.wrap` | Line wrap | `prose` | one of off, prose, window, column | Where long lines wrap. Prose is the source of a Markdown file; code keeps its lines whole. |
| `editor.wrap_column` | Wrap column | `100` | a whole number from 40 to 200 | The column long lines wrap at when wrapping at a column. |
| `editor.vim` | Vim keys | `false` | true or false | Edits with Vim keys. |
| `editor.indentation` | Indentation | `spaces` | one of spaces, tabs | What the Tab key inserts in a new file. Existing files keep their own. |
| `editor.tab_width` | Tab width | `4` | a whole number from 1 to 16 | How many columns a tab takes. |
| `editor.save_policy` | Saving | `manual` | one of manual, on_focus_loss, after_delay | When changes are written to the file. |
| `editor.save_delay` | Save delay | `1s` | a time from 200ms to 1m, written like 500ms, 2s, 5m or 1h | How long a pause lasts before saving after a pause. |
| `editor.trim_trailing_whitespace` | Trim trailing spaces | `false` | true or false | Removes spaces at the end of lines when saving. |
| `editor.final_newline` | Final newline | `true` | true or false | Ends a saved file with a newline. |

## Markdown

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `markdown.font` | Text font | `sans-serif` | the name of a font family | The font of rendered text. |
| `markdown.font_size` | Text size | `16` | a whole number from 9 to 32 | The size of rendered text, in points. |
| `markdown.line_height` | Line height | `1.5` | a number from 1.0 to 2.4 in steps of 0.05 | The height of a rendered line as a multiple of the text size. |
| `markdown.reading_width` | Reading width | `880` | a whole number from 480 to 1600 in steps of 20 | The width of the column of rendered text, in pixels. |
| `markdown.view` | View | `live` | one of live, source, split | How a Markdown file opens. |
| `markdown.continue_lists` | Continue lists | `true` | true or false | Enter starts the next list item or quote line. |
| `markdown.list_marker` | List marker | `dash` | one of dash, asterisk, plus | The character new list items start with. |
| `markdown.picture_folder` | Picture folder | `assets` | text of at most 255 bytes | Where pasted pictures are saved, relative to the file. |

## Files

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `files.hidden` | Hidden files | `shown` | one of shown, hidden | Whether files whose names start with a dot appear in the tree. |
| `files.ignored` | Git ignored files | `dimmed` | one of shown, dimmed, hidden | How files that git ignores appear in the tree. |
| `files.sort_order` | Sort order | `type` | one of type, mixed, name_descending, extension | How the tree orders its entries. By type, hidden folders come first, then folders, hidden files and files. |
| `files.excluded` | Excluded names | `.git, .DS_Store` | a list of texts | Names that never appear in the tree. |
| `files.large_file_limit` | Large file limit | `10` | a whole number from 1 to 512 | The size in megabytes above which a file is not opened as text. |

## Terminal app

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `keys.prefix` | Prefix key | `Ctrl+B` | a shortcut such as Ctrl+Shift+T, a single character, or none. Applies: in the terminal app | Leads to everything: press it, then the key the panel shows. Twice sends it to the program. A single character stays one where you write, and Ctrl+B leads there. |
| `keys.sessions` | Session letters | `Ctrl+Space` | a shortcut such as Ctrl+Shift+T, a single character, or none. Applies: in the terminal app | Shows the letter of every session of the terminal app: press it, then the letter. |
| `terminal_app.key_panel_after` | Key panel after | `300ms` | a time from 0ms to 5s, written like 500ms, 2s, 5m or 1h | How long the prefix waits for the next key before the panel shows what you can press. |
| `terminal_app.icons` | Icons | `auto` | one of auto, nerd, plain | Nerd Font icons or plain characters. Auto uses the icons where the terminal brings them or a Nerd Font is installed. |
| `terminal_app.colours` | Colours | `theme` | one of theme, terminal | The theme of Vlad, or the colours your terminal already has. |
| `terminal_app.motion` | Motion | `true` | true or false | Turns the mark of a working agent. Reduced motion in Appearance also stops it. |
| `terminal_app.sidebar` | Sidebar | `shown` | one of shown, hidden | Whether the sidebar of the terminal app is there. Hidden, the terminal has the whole screen. |
| `terminal_app.sidebar_width` | Width | `32` | a whole number from 20 to 80 | The width of the sidebar of the terminal app, in columns. |
| `terminal_app.sidebar_side` | Side | `window` | one of window, left, right | Which side of the terminal app the sidebar is on. |
| `terminal_app.sidebar_sections` | Sections | `spaces, usage, meters` | a list of distinct names among spaces, usage, meters | Which parts the sidebar of the terminal app shows, from top to bottom. |
| `terminal_app.folded_machines` | Folded machines | empty | a list of texts | The machines whose spaces the sidebar of the terminal app keeps folded. Folding one there writes it here. |
| `terminal_app.phone_view` | Phone view | `auto` | one of auto, on, off | Shows one thing at a time, over the full width: the list or the terminal. Auto does it below 64 columns. |
| `terminal_app.place_line` | Line below the terminal | `true` | true or false | Tells where you are, how many agents need you and the way to the list, on a phone and wherever the sidebar has no room. |
| `terminal_app.mouse` | Mouse | `true` | true or false | Whether the terminal app hears the mouse. Off, your terminal selects text as usual. |

## Updates

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `updates.check` | Look for new versions | `true` | true or false | Looks once a day whether a new version of Vlad is out and gets it ready. Nothing changes until you say so, and nothing about you is sent. |

## Shortcuts

| Key | Name | Default | Accepted | What it does |
|---|---|---|---|---|
| `keys.switch_view` | Switch view | `Ctrl+Q` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Switches between Agents and Editor. |
| `keys.last_file` | Last file | `Ctrl+E` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Shows the last file, or minimises it again. |
| `keys.toggle_sidebar` | Sidebar | `Ctrl+Shift+E` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Shows or hides the sidebar. |
| `keys.focus_sidebar` | Focus sidebar | `Ctrl+Shift+S` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Moves the keyboard to the sidebar and back. |
| `keys.breadcrumb` | Breadcrumb | `Ctrl+Shift+B` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Lists the tabs of the space, or the open files, at the top of the window. |
| `keys.crypt` | Crypt | `Ctrl+Shift+A` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Shows every session on one wall, or goes back to the one you were in. |
| `keys.conversation` | Conversation | `Ctrl+Shift+Q` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Turns a session of an agent from its conversation to its terminal and back. |
| `keys.usage` | Usage | `Ctrl+Shift+U` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Shows or leaves the usage page. |
| `keys.settings` | Settings | `Ctrl+,` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Shows or leaves the settings. |
| `keys.new_terminal` | New terminal | `Ctrl+Shift+T` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Opens a terminal in a new tab. |
| `keys.rename_tab` | Rename tab | `Ctrl+Shift+R` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Lets you type a new name for the selected tab. |
| `keys.close_terminal` | Close terminal | `Ctrl+Shift+W` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Closes the selected terminal. |
| `keys.next_tab` | Next tab | `Ctrl+Tab` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects the next tab. |
| `keys.previous_tab` | Previous tab | `Ctrl+Shift+Tab` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects the previous tab. |
| `keys.go_to_tab_1` | Go to tab 1 | Linux and Windows: `Alt+1`<br>macOS only: `Cmd+1` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 1. |
| `keys.go_to_tab_2` | Go to tab 2 | Linux and Windows: `Alt+2`<br>macOS only: `Cmd+2` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 2. |
| `keys.go_to_tab_3` | Go to tab 3 | Linux and Windows: `Alt+3`<br>macOS only: `Cmd+3` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 3. |
| `keys.go_to_tab_4` | Go to tab 4 | Linux and Windows: `Alt+4`<br>macOS only: `Cmd+4` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 4. |
| `keys.go_to_tab_5` | Go to tab 5 | Linux and Windows: `Alt+5`<br>macOS only: `Cmd+5` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 5. |
| `keys.go_to_tab_6` | Go to tab 6 | Linux and Windows: `Alt+6`<br>macOS only: `Cmd+6` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 6. |
| `keys.go_to_tab_7` | Go to tab 7 | Linux and Windows: `Alt+7`<br>macOS only: `Cmd+7` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 7. |
| `keys.go_to_tab_8` | Go to tab 8 | Linux and Windows: `Alt+8`<br>macOS only: `Cmd+8` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 8. |
| `keys.go_to_tab_9` | Go to tab 9 | Linux and Windows: `Alt+9`<br>macOS only: `Cmd+9` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Selects tab 9. |
| `keys.jump` | Jump key | `Ctrl+B` | a shortcut such as Ctrl+Shift+T, a single character, or none. Applies: in a terminal of the window | In a terminal, shows the letter of every session: press it, then the letter. Twice sends it once to the program. |
| `keys.next_machine` | Next machine | `Ctrl+Alt+Down` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, focuses the next one. |
| `keys.previous_machine` | Previous machine | `Ctrl+Alt+Up` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, focuses the previous one. |
| `keys.all_machines` | All machines | `Ctrl+Alt+0` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows all of them. |
| `keys.focus_machine_1` | Focus machine 1 | `Ctrl+Alt+1` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 1 of the sidebar. |
| `keys.focus_machine_2` | Focus machine 2 | `Ctrl+Alt+2` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 2 of the sidebar. |
| `keys.focus_machine_3` | Focus machine 3 | `Ctrl+Alt+3` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 3 of the sidebar. |
| `keys.focus_machine_4` | Focus machine 4 | `Ctrl+Alt+4` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 4 of the sidebar. |
| `keys.focus_machine_5` | Focus machine 5 | `Ctrl+Alt+5` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 5 of the sidebar. |
| `keys.focus_machine_6` | Focus machine 6 | `Ctrl+Alt+6` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 6 of the sidebar. |
| `keys.focus_machine_7` | Focus machine 7 | `Ctrl+Alt+7` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 7 of the sidebar. |
| `keys.focus_machine_8` | Focus machine 8 | `Ctrl+Alt+8` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 8 of the sidebar. |
| `keys.focus_machine_9` | Focus machine 9 | `Ctrl+Alt+9` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | With several machines, shows only machine 9 of the sidebar. |
| `keys.larger_text` | Larger text | `Ctrl+Shift+Plus` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Makes the text of what is shown larger: a terminal, a conversation or a file. |
| `keys.smaller_text` | Smaller text | `Ctrl+Shift+Minus` | a shortcut such as Ctrl+Shift+T, or none. Applies: everywhere | Makes the text of what is shown smaller: a terminal, a conversation or a file. |
| `keys.terminal_copy` | Copy | `Ctrl+Shift+C` | a shortcut such as Ctrl+Shift+T, or none. Applies: in a terminal | Copies the selection of a terminal. |
| `keys.terminal_paste` | Paste | `Ctrl+Shift+V` | a shortcut such as Ctrl+Shift+T, or none. Applies: in a terminal | Pastes into a terminal. |
| `keys.terminal_search` | Search history | `Ctrl+Shift+F` | a shortcut such as Ctrl+Shift+T, or none. Applies: in a terminal | Searches the history of a terminal. |
| `keys.terminal_page_up` | Scroll up a page | `Alt+Shift+PageUp` | a shortcut such as Ctrl+Shift+T, or none. Applies: in a terminal | Scrolls a terminal one page up. |
| `keys.terminal_page_down` | Scroll down a page | `Alt+Shift+PageDown` | a shortcut such as Ctrl+Shift+T, or none. Applies: in a terminal | Scrolls a terminal one page down. |
| `keys.save` | Save | `Ctrl+S` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Saves the file. |
| `keys.undo` | Undo | `Ctrl+Z` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Undoes the last change. |
| `keys.redo` | Redo | `Ctrl+Shift+Z` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Redoes the last undone change. |
| `keys.cut` | Cut | `Ctrl+X` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Cuts the selection. |
| `keys.copy` | Copy | `Ctrl+C` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Copies the selection. |
| `keys.paste` | Paste | `Ctrl+V` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Pastes the clipboard. |
| `keys.select_all` | Select all | `Ctrl+A` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Selects the whole file. |
| `keys.find` | Find | `Ctrl+F` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Searches the file. |
| `keys.replace` | Replace | `Ctrl+H` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Searches and replaces. |
| `keys.find_next` | Next match | `F3` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Goes to the next match. |
| `keys.find_previous` | Previous match | `Shift+F3` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Goes to the previous match. |
| `keys.go_to_line` | Go to line | `Ctrl+G` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Moves the cursor to a line by number. |
| `keys.quick_open` | Open file | `Ctrl+P` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Finds a file by name and opens it. |
| `keys.close_file` | Close file | `Ctrl+W` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Closes the open file. |
| `keys.toggle_comment` | Comment lines | `Ctrl+/` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Comments or uncomments the selected lines. |
| `keys.duplicate_line` | Duplicate line | `Ctrl+Shift+D` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Copies the line below itself. |
| `keys.move_line_up` | Move line up | `Alt+Up` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Moves the line up. |
| `keys.move_line_down` | Move line down | `Alt+Down` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Moves the line down. |
| `keys.fold` | Fold | `Ctrl+Shift+[` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Folds the section of a Markdown page at the cursor. |
| `keys.unfold` | Unfold | `Ctrl+Shift+]` | a shortcut such as Ctrl+Shift+T, or none. Applies: in the editor | Unfolds the section of a Markdown page at the cursor. |
| `keys.bold` | Bold | `Ctrl+B` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Makes the selection bold. |
| `keys.italic` | Italic | `Ctrl+I` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Makes the selection italic. |
| `keys.strikethrough` | Strikethrough | `Ctrl+Shift+X` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Strikes the selection through. |
| `keys.inline_code` | Inline code | `` Ctrl+` `` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Formats the selection as code. |
| `keys.link` | Link | `Ctrl+K` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Turns the selection into a link. |
| `keys.toggle_task` | Tick task | `Ctrl+Enter` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Ticks or unticks the task at the cursor. |
| `keys.change_view` | Change view | `Ctrl+Shift+M` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Cycles between live preview, source and split. |
| `keys.outline` | Outline | `Ctrl+Shift+O` | a shortcut such as Ctrl+Shift+T, or none. Applies: in markdown | Shows or hides the outline. |
