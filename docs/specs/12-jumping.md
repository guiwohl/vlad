# Jumping between sessions

A person with many sessions goes to any of them in two keys, without looking for it in a list.

## Keys

The prefix is `Ctrl+B`, the one of tmux, and it waits without a time limit. Below it is written `P`.

| Keys | What happens |
|---|---|
| `P` then a letter | The session with that letter is shown |
| `P` `P` | The program receives it once, so tmux inside Vlad still works |
| `P` `Tab` | The session shown before this one; again to come back |
| `P` `Space` | The next agent that needs the person: waiting first, then finished and unseen, oldest first |
| `P` `/` | Search by name over all sessions |
| `P` `.` | [The Crypt](../window.md#the-crypt), with every session on one wall; only in the window |
| `P` `Escape`, or a key without a meaning | Nothing; the key does not reach the program |

- It works only while a terminal of the Agents view has the keyboard. In the editor, the last file, a Markdown
  text, any field, menu, question or panel, the prefix is an ordinary key: `Ctrl+B` is Bold in Markdown.
- Pasted text and composed text are never read as the prefix. A held prefix counts once.
- While it waits, a key that repeats because it is held goes nowhere: Ctrl may be let go before B.
- Losing the focus of the window, or a click, ends the waiting.
- In `vlad tui` the prefix is `keys.sessions`, `Ctrl+Space`, because `Ctrl+B` leads to everything there; `Ctrl+B` `g` shows
  the letters too.
- In the window the prefix is a setting, `keys.jump`: a shortcut (`Ctrl+B`, `Alt+Space`), one character (`=`, `#`), or `none`. Of a
  character, what counts is the character, not the place of the key. A shortcut of the whole window is reported as a conflict; one of the editor or of Markdown is not.

## Letters

- Each session has its letter for life. It does not change with order, folder, name or restart, and it is the
  same in every window and in the terminal application, so the core gives and keeps it.
- A new session takes the first free letter of: the initials of its name, the other letters of its name, the
  alphabet. Its name is what is shown when it is born, or its program.
- Four letters (`q`, `w`, `x`, `z`) begin codes of two, so no code is the beginning of another. They are used
  when the other 22 are taken.
- The letter of a closed session is free again, the longest unused first.
- A person can choose the letter in the menu of the session; if it is taken the two exchange.
- There are 126 codes. A session beyond them has none until one is chosen for it; the search still finds it.
- The core tells the codes as a subject of their own, `jumping`, and keeps them in `organisation.json` with those
  given back and the number of jumps made. A file from before has none, so its sessions get theirs in the order of the list.

## Look

- After the prefix the letter of every session appears in the place of its icon, without moving anything, at once.
  Agents that need the person keep their mark.
- Folded folders open for as long as the letters are shown, and close again after the jump. A hidden sidebar
  shows itself the same way. If the list is longer than the window, it is packed so that all letters are seen:
  a panel over the window, as high as what it holds, with as few columns as fit and each space's sessions under its
  avatar and name. A space that goes on in the next column is named again there. Letters out of sight still work.
- After the first key of a code of two, the others fade.
- The jump is immediate: the session is on the next frame, and the selection travels behind it.
- When no key follows for a second, a panel at the foot, centred beside the letters, says what can be pressed: a letter,
  `Space`, `Tab`, `/`, `.` in the window, the prefix again, `Escape`. A quick jump never shows it. It explains the letters once and names no
  session. It leaves with the waiting, and the first letter of a code of two keeps it.
- What would do nothing now is quiet and keeps its place: `Space` when no agent needs the person, and all but the letter
  and `Escape` after the first letter of two.
- The panel is in two columns, in one where there is no room. It never covers a letter and never takes the pointer.
- Its entries come from one list beside the meanings of the keys, for the window and for `vlad tui`.
