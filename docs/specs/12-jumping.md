# Jumping between sessions

A person with many sessions goes to any of them in two keys, without looking for it in a list.

## Keys

The prefix is `=`, as in tmux, and it waits without a time limit.

| Keys | What happens |
|---|---|
| `=` then a letter | The session with that letter is shown |
| `=` `=` | One `=` is typed into the program |
| `=` `Tab` | The session shown before this one; again to come back |
| `=` `Space` | The next agent that needs the person: waiting first, then finished and unseen, oldest first |
| `=` `/` | Search by name over all sessions |
| `=` `Escape`, or a key without a meaning | Nothing; the key does not reach the program |

- It works only while a terminal of the Agents view has the keyboard. In the editor, the last file, a Markdown
  text, any field, menu, question or panel, `=` is an ordinary character.
- Pasted text and composed text are never read as the prefix. A held `=` counts once.
- With another modifier (Ctrl, Alt, Super) it is not the prefix. What counts is the character, not the place of the key.
- Losing the focus of the window, or a click, ends the waiting.
- The prefix is a setting, `keys.jump`; empty turns it off.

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

- After `=` the letter of every session appears in the place of its icon, without moving anything, at once.
  Agents that need the person keep their mark.
- Folded folders open for as long as the letters are shown, and close again after the jump. A hidden sidebar
  shows itself the same way. If the list is longer than the window, it is packed so that all letters are seen;
  letters out of sight still work.
- After the first key of a code of two, the others fade.
- The jump is immediate: the session is on the next frame, and the selection travels behind it.
- The first times, one quiet line at the foot says what `Space`, `Tab` and `/` do; after ten jumps it is gone.
