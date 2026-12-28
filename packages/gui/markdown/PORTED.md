# Ported files

Everything here is Apache 2.0. Winc is v0.1.970 (Apache 2.0). The numbers live in `packages/gui/tokens/prose.blood` and `page_tools.blood`.

| Our file | Their file | What changed |
|---|---|---|
| `flow.blood`, `passage.blood` | `winc-typeset/src/inline.rs` | Same places to break a line and same grounds under code and highlights; every letter keeps its position in the source |
| `blocks.blood`, `lists.blood` | `winc-typeset/src/lib.rs` | Same sizes, margins, markers and bars; notes stay where they are written instead of moving to the end |
| `table.blood` | `winc-typeset/src/table.rs` | Same column widths, padding and frame |
| `code.blood` | `winc-typeset/src/code.rs`, `raw.rs` | Same frame and spacing; colours come from Blood's `syntax` |
| `inlines.blood` | `winc-preview/src/markdown/live.rs` | Same rule for which marks appear; it asks the tree instead of scanning the text |
| `caret.blood`, `movement.blood`, `pointer.blood` | `winc-app/src/app/preview/markdown*` | Same caret box and movement by the lines on screen |
| `slash.blood`, `bar.blood`, `tools.blood`, `margin.blood`, `view.blood` | `winc-app/src/app/preview/markdown*`, `winc-app/src/view/preview/markdown.rs` | Same menus, bars, numbers and places; drawn with our theme and icons |
| `flowchart.blood`, numbers in `tokens/diagram.blood` | `winc-typeset/src/diagram.rs` | Same shapes, strokes, heads and gaps around words; Blood's `mermaid` places the nodes, so a diamond is a little taller |
| `outline_marks.blood` | `winc-app/src/view/preview/markdown*` | Same marks and card; no pin and no fade |
| `details.blood`, `contents.blood` | `winc-typeset/src/block.rs`, `winc-preview/src/markdown.rs` | Same indent, arrow, gap and nesting |

`arrangement.blood`, `scrolling.blood`, `page.blood`, `diagram.blood` and `formula.blood` are ours: the page is held by the block at the top of the window, so an edit above never moves what is on screen.
