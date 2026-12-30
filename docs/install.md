# Install Vlad

Vlad is built from source on Linux, and on a Mac with Apple Silicon and macOS 15 or later. You need:

- [Blood](https://github.com/anomalyco/blood) 0.0.26
- [just](https://just.systems)
- a C compiler; on a Mac, the Command Line Tools of Xcode: `xcode-select --install`
- on Linux only, wgpu-native 29 in `~/.local/wgpu-native`, for the window

```sh
git clone https://github.com/guiwohl/vlad
cd vlad
just install
vlad doctor
```

On Linux, `just install` puts `vlad` and `vlad-window` in `~/.local/bin`, and Vlad among your applications. On a Mac it puts
`Vlad.app` in `~/Applications` and a link to `vlad` in `~/.local/bin`.

If macOS refuses to open Vlad, go to System Settings, Privacy & Security, and choose Open Anyway.

`vlad doctor` says what is missing. `just uninstall` takes the programs out.

To update, pull and run `just install` again. Your agents go on:
[what happens then](how-it-works.md#replacing-the-core).
