# How Vlad was compared

Measured on 28 December 2026, on a laptop with a Ryzen 7 5825U and 32 GB of memory, running
Arch Linux. We made Vlad and ran the tests ourselves, so read the numbers with that in mind.

## Time to open and memory

| | Version | Median time | Fastest to slowest | Memory at rest | Runs |
|---|---|--:|--:|--:|--:|
| Vlad | 0.1.0 | 457 ms | 410 to 984 ms | 59 MB | 7 |
| Herdr app | 0.1.21 | 820 ms | 517 to 1022 ms | 93 MB | 7 |
| Orca | 1.4.326 | 3066 ms | 1859 to 4881 ms | 778 MB | 7 |
| `vlad tui` | 0.1.0 | 115 ms | 110 to 122 ms | 7.1 MB | 9 |
| Herdr | 0.9.5 | 347 ms | 66 to 408 ms | 28 MB | 9 |
| tmux | 3.8 | 40 ms | 30 to 48 ms | 4.8 MB | 9 |

- Every run started from an empty home folder, without network, and started the program's own
  background process too. The programs took turns, so a busy moment did not fall on one alone.
- The laptop was busy with other work. The times are therefore higher, and further apart, than on
  a quiet machine. Memory hardly moved between runs.
- For a window, the time ends when the window appears on an invisible Sway screen of 1920 × 1080.
  For a terminal program, it ends when its first screen has been written.
- Memory is the proportional share (PSS) of all processes of the program, a few seconds after
  opening: 8 s for Vlad and the Herdr app, 12 s for Orca, 3 s in the terminal. Graphics memory is
  not counted.
- These are first screens with no agent running. tmux, Herdr and Orca open a shell at once, and
  Vlad does not. Herdr's update check, a `curl` of 4 MB, was left out of its memory.

## Package

This is the compressed download for Linux on x86-64.

| | Size | What it is |
|---|--:|---|
| Vlad | 8.5 MB | An estimate: both programs and wgpu-native, packed with zstd. There is no package yet |
| Herdr app | 40.1 MB | The app and its core, 0.1.21 |
| Orca | 234.8 MB | The rpm, its smallest Linux package, 1.4.326 |
| Herdr | 30.3 MB | The published program, which is not compressed |
| tmux | 0.6 MB | The Arch Linux package |

## Features

Read in each project's own documentation on 28 December 2026. A missing answer is written as –,
never as no. Tell us if one is wrong.

- **Herdr:** [concepts](https://herdr.dev/tui/docs/concepts/), [plugins](https://herdr.dev/tui/docs/plugins/), [worktrees](https://herdr.dev/tui/docs/socket-api/), [install](https://herdr.dev/tui/docs/install/)
- **Herdr app:** [readme](https://github.com/herdrdev/herdr-app/blob/master/README.md), [changelog](https://github.com/herdrdev/herdr-app/blob/master/CHANGELOG.md), [mods](https://herdr.dev/gallery/?type=mods)
- **Orca:** [editor](https://orca.dev/docs/editing/monaco), [Markdown](https://orca.dev/docs/editing/markdown), [changes](https://orca.dev/docs/review/diff-viewer), [usage](https://orca.dev/docs/agents/usage-tracking), [worktrees](https://orca.dev/docs/model/worktrees), [panes](https://orca.dev/docs/model/tabs-panes-splits), [plugins](https://orca.dev/docs/plugins/overview), [install](https://orca.dev/docs/install)
- **Rex:** [overview](https://superlogical.com/rex), [changelog](https://superlogical.com/rex/changelog), [install](https://www.superlogical.com/rex/docs/installation.md)
- **tmux:** [manual](https://raw.githubusercontent.com/tmux/tmux/3.8/tmux.1), [readme](https://raw.githubusercontent.com/tmux/tmux/3.8/README)

Rex's file viewer and plugins are in preview.
