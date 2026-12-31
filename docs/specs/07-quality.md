# Quality

A rule that matters is enforced by a machine. The rest is advice.

## Refused automatically

| Rule | Enforced by |
|---|---|
| Domain code touches no file, clock, process or network | Blood capabilities (`caps: []`) |
| Packages depend only as the architecture table says | `guard`, from `architecture.toml` |
| No comments in code | `guard` |
| No file over 400 lines, no unowned exception to any rule | `guard`; files a program writes and the skill taken from Blood are left as they come |
| A setting without title, explanation, default and limits | the type of a catalogue entry |
| A contract change without a version change | `guard`, against the recorded contract |
| Compiler and lint warnings | `blood check`, `blood lint` |
| Visual change nobody approved | rendered pictures compared by `just pictures` before a merge |
| Unlocked or unpinned dependency | `--frozen`, pinned toolchain, actions pinned by hash |

## Tests

- The failing test comes first. It names a rule in the language of the product.
- Rules are tested in memory, with a fake clock and file system. They run in seconds.
- The contract is tested by properties: whatever is encoded decodes to itself; any bytes are survived.
- Documents are tested against a simple model: random edits and undos must agree with it.
- A few tests run the real processes: the core is killed while an agent works, and the agent survives.
- A test that has not been seen failing does not count.

Blood skips tests whose results cannot have changed, so the everyday command is fast.

```
just test             what the change affects
just test agents      one package
just check            everything the pull request will be judged on
```

## Continuous integration

Guard, check and lint; tests; real-process tests: each on Linux and on macOS. A test that needs something only one system has
names it with `@target`; every other test runs on both. Windows has [a workflow of its own](14-windows.md#proof). Pictures depend on fonts and on the graphics card, so
they run on the development machine, and so does `just pace`, which times typing; a software graphics driver in CI comes with the first release. A release is
built only from a green main.
