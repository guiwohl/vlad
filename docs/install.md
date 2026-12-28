# Install Vlad

Vlad is built from source on Linux. You need:

- [Blood](https://github.com/anomalyco/blood) 0.0.25
- [just](https://just.systems)
- a C compiler
- wgpu-native 29 in `~/.local/wgpu-native`, for the window

```sh
git clone https://github.com/guiwohl/vlad
cd vlad
just install
vlad doctor
```

`just install` puts `vlad` and `vlad-window` in `~/.local/bin`, and Vlad among your applications.
`vlad doctor` says what is missing. `just uninstall` takes the programs out.

To update, pull and run `just install` again. Your agents go on:
[what happens then](how-it-works.md#replacing-the-core).
