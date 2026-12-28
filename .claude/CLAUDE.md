# Vlad: AI Instructions

A manager for coding agents with a Markdown editor, for Linux, written in Blood. One background core owns
every rule and all state; the window, the terminal interface and the command line only show and ask.
Start at [How Vlad works](../docs/how-it-works.md); the decisions live in [`docs/specs`](../docs/specs).

## Core beliefs

### P0: Non-negotiable

- **Agents never die because of us.** No crash, update or closed window may end a terminal. The holder keeps them
  open and has no feature of its own; think twice before changing it
  ([why](../docs/specs/01-architecture.md#two-background-processes)).
- **Rules live in the core, never in a client.** The window, the terminal interface and the command line do not know each
  other. What two of them must say alike goes in `presenting`.
- **Test first, always.** Write the failing test, see it fail for the right reason, then write the code. A test never
  seen failing proves nothing: one that passes before the change is wrong.
- **Never touch the running Vlad.** The owner works in it. A program started by a test or a trial gets its own
  `VLAD_INSTANCE` and temporary `HOME` and XDG folders, opens no window on the desktop, and is ended by pid, never by name.
- **Licences are a wall.** Never open the source of Winc v0.2.0 or later (GPL 3.0), nor take code from a
  project without a licence. Watching how a program behaves is fine ([sources](../docs/specs/09-licensing.md)).
- **This repository is public.** No keys, transcripts, screenshots of a real desktop, or names of real projects,
  sessions or people. Samples use invented names.
- **No comments in code.** Names and small functions carry the meaning, and the reasons go in `docs/`. `guard` refuses comments.
- **Evidence before completion.** Say done, fixed or passing only after running the check and reading its output,
  delegated work included. Say plainly what was not tested; a real touchpad, a real screen and real agents count.
- **A diagnosis is a claim.** Separate what was seen from what is guessed, and test the guess in the cheapest way before fixing.

### P1: Standard

- **Fast is a feature.** An idle window draws nothing, and typing never waits. Measure with `just pace`.
- **Nothing extra.** No plugins, no option nobody asked for, no layer with a single user, no compatibility nobody needs.
- **Almost everything is a setting.** Add it to the catalogue in `packages/settings`: the window, the terminal interface,
  `vlad config` and [the reference](../docs/settings.md) come from it.
- **Deep knowledge goes in `docs/`,** in the document closest to the subject, in the same change as the code.

## Interface

Read [Look and motion](../docs/specs/10-look-and-motion.md) before any visual change.

- Build with `gui/parts`, `gui/tokens`, `gui/theme` and `gui/motion`. A missing part is added there, not drawn on the spot.
- Motion is short, starts from what caused it, can be reversed halfway and respects reduced motion.
- The focus ring shows only to someone walking with the keyboard. Nothing opens with an item already chosen,
  except the confirming answer of a question.
- Notifications tell what deserves an interruption, never usage or computer resources.
- Look at the picture you changed, dark and light, before saying it is ready.

## Commands

Use the recipes of the `justfile`; `just` alone lists them.

| What | Command |
|---|---|
| Test what a change affects | `just test` |
| Test a package, folder or file | `just test packages/gui/app` |
| Tests that start real processes | `just test-processes` |
| Tests that compare drawn pixels | `just test-pictures` |
| Time of typing and drawing | `just pace` |
| Rules of the repository | `just guard` |
| Compiler and lint | `just lint` |
| Compare every picture | `just pictures` |
| Draw some pictures, to look at them | `just pictures only <part of a name>` |
| Accept a picture you looked at | `just pictures accept <part of a name>` |
| Everything, before a pull request | `just check` |
| Build both programs | `just build` |

Only the owner decides to run `just install`: it replaces the programs they are using.

Two recorded files change only on purpose; read the difference before committing it:

- The contract: raise its version ([rules](../docs/specs/02-contract.md)), then run its test with `VLAD_RECORD_CONTRACT=1`.
- The screens of the terminal interface: run `packages/tui/screens_tests.blood` with `VLAD_RECORD_SCREENS=1`.

## Traps

- **One build per worktree.** Two `blood` commands in the same checkout collide, and an edit during a build ends up
  half inside it. Work at the same time needs its own worktree under `.worktrees/`, removed after the merge.
- **A test picked by nothing passes nothing.** Read `picked` and `failed` in the last line, not the absence of red.
- **Time limits fail on a loaded machine.** Run a failing pace or process test again alone before believing it.
- **A program started by a test can outlive it.** Look for leftovers when a run is interrupted.
- **Blood changes fast.** The version is pinned in `workspace.blood`. Trust the skill, `blood guide` and `blood show`,
  not memory.

## Architecture rules

- Domain packages declare `caps: []`: no file, clock, process or network.
- Who may depend on whom is in `architecture.toml`, and the table in
  [Architecture](../docs/specs/01-architecture.md#packages) says the same. Change both together.
- A file has at most 400 lines. When it grows past that, split it by reason to change.

## Git

- Branch from `main`, never push to it directly, and open a pull request. `main` always works.
- Conventional Commits, in English: `feat(gui): ...`, `fix: ...`, `docs: ...`.
- Never push a tag or publish a release without the owner's word.
- A commit that ports code says where it came from, and `NOTICE` is updated with it.

## Skills

- `blood`: load it before writing or reviewing any `.blood` file. It is Blood's own skill, unchanged, for the pinned
  version; replace it together with the toolchain.
