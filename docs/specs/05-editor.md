# Editor

Version 1 does two things: it shows any file well, and it edits Markdown superbly.

## Files

- A tree of every file and folder, with git marks, that follows changes on disk. Folders unroll and roll
  up; files that arrive, move or leave do so visibly, and a press always reaches the row that is seen.
- The editor has its own list of folders. It knows nothing of spaces and tabs: changing one side never changes the
  other. The list starts empty and is kept by the core; each window remembers which folder it uses.
- Above the tree: Files, Go to file and Changes; then the folder in use, which opens the list of folders,
  and the orders for the tree. A row's own menu opens with the right button or Shift+F10.
- "Add folder" opens the desktop's own picker. The trash beside a folder takes it out of the list at once and never
  touches the disk; open files stay open, unsaved text included. Removing the folder in use moves to its neighbour.
- A file opened from elsewhere turns the editor to the listed folder that holds it most closely, unless the one in
  use holds it. A file in no listed folder is shown and the folder stays.
- A folder without a repository shows nothing about git: no Changes, no dot, no letters.
- Source code opens with correct colours. It can be edited as plain text; nothing more is promised.
- Images open. Binary and very large files say what they are instead of freezing.
- Git: branch, changed files, a readable diff, stage, unstage, commit. Nothing that rewrites history.

## Markdown

The reference is Winc. Its preview must be matched in measure, rhythm and behaviour, and compared
picture by picture.

- Live preview: the rendered page is the editor. The marks of the block under the cursor appear.
- Source only, and source beside the preview, with scrolling kept together.
- Headings, emphasis, lists, tasks, quotes, tables, code with colours, images, links, footnotes, rules,
  front matter, callouts, mathematics and Mermaid.
- Enter continues lists and quotes; Tab changes level; tables move by cell; `/` inserts a block.
- Selecting text offers formatting; pasting a link over text links it; pasting a picture saves it.
- An outline, folding, search and replace.
- Vim keys can be switched on and off.

## Never lose text

Unsaved text survives a crash of any process. A file changed on disk while it is being edited is shown
as a conflict, and both versions remain available. Saving is atomic.

A language server is decided when this stage is built.
