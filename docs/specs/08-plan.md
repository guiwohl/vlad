# Plan

## How this goes fast without going wrong

1. Decide the seams first. Packages meet only at typed boundaries, so they can be built at the same time.
2. One owner per package. Each works in its own worktree and merges when its own checks are green.
3. Reuse what Blood ships: terminal emulation, terminal widget, Markdown parsing, Mermaid, syntax, git,
   diff, file watching, terminal interface.
4. Pictures without a window. Every screen can be rendered to a file, so looks are checked by machine.
5. Fast feedback: domain tests never start a process, and unchanged results are not recomputed.
6. Machines hold the line. Review is spent on design, not on rules a tool can check.

## Stages

| Stage | Exists at the end | Proof |
|---|---|---|
| 0 Proof | The risky assumptions are answered | below |
| 1 Foundation | Repository, guard, CI, contract, settings, holder, core, CLI | An agent survives the death of the core |
| 2 Terminal | A window with a terminal that is pleasant all day | Pictures, input tests, throughput measured |
| 3 Agents | Everything in [Agents](04-agents.md) | Usable daily |
| 4 Files | Tree, tabs, code colours, images | Pictures; a large repository stays fluid |
| 5 Markdown | The preview and editor | Pictures beside the reference |
| 6 Vim and git | Both, switchable and complete for version 1 | Behaviour tests |
| 7 Terminal app | The same product in a terminal | Rendered screens |
| 8 SSH ready | The contract runs through a pipe in a test | No feature is exposed yet |

## Proof so far

| Question | Answer |
|---|---|
| Does Blood draw a window here? | Yes, off screen, on the real graphics card |
| Does its terminal widget draw a real program? | Yes: colours, accents, Powerline shapes |
| Accents through dead keys | Blood composes them through xkb; to be confirmed by hand |
| CJK, emoji and symbol glyphs | Drawn through fallback fonts; emoji are gray |
| Input methods on Wayland | **Not available** in this Blood version |
| Agents surviving the core | Yes: the core was killed with `kill -9` and the same program went on |
| Markdown close enough to the reference | Yes, compared picture by picture; colours follow the theme |

## Status

All eight stages are built. The findings of an independent review of the interfaces are being fixed.

Not proven yet, because no test can or should do it alone:

- A long day of use in a real window: motion, dragging, accents, notifications.
- Real Claude and Codex sessions with their hooks installed.
- A real machine at the other end of `VLAD_HOST`.

Left out of version 1, knowingly:

- Input methods on Wayland, coloured emoji, ligatures and Gantt drawings: Blood does not offer them.
- Spell check, pictures from the web, language servers and plugins.
- Pictures and the split page in the terminal interface.
