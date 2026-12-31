# Release a version

A tag builds, tests, signs and drafts a release. A person publishes it.

## Once: the signing key

Vlad takes a new version only when its list is signed with a key whose public half is compiled in. Make the key on your own
machine and never put it in the repository.

```sh
umask 077
openssl genpkey -algorithm ed25519 -out ~/vlad-release-key.pem
openssl pkey -in ~/vlad-release-key.pem -pubout -outform DER | tail -c 32 | base64
```

1. Put the printed line in `packages/releases/keys.blood`: `pub const KEYS: [str; 1] = ["..."]`.
   While the list is empty, Vlad never looks for a version.
2. Give GitHub the private half: `gh secret set VLAD_RELEASE_KEY --repo guiwohl/vlad < ~/vlad-release-key.pem`.
3. Keep the file somewhere safe and offline, then remove it from the machine. Whoever has it can sign a version that every
   copy of Vlad believes. If it is lost, no installed copy can be updated any more.

To change the key one day, add the new public half as a second entry and release that version signed with the old key. Once
people have it, change the secret, and drop the old entry in a later version.

## Each version

1. Set `PRODUCT_VERSION` in `packages/contract/identity.blood`, and the same `version` in `packages/cli/package.blood` and
   `packages/windows_window/package.blood`, which Windows shows.
2. Write a section `## 1.2.3 - 2027-01-31` in `CHANGELOG.md`, one line for each thing that is new. People read these lines in
   the window, where about two of them fit: put the best first, in plain words.
3. Merge to `main` through a pull request. It rehearses all of this without publishing anything.
4. `git tag v1.2.3 && git push origin v1.2.3`.
5. Open the draft on the releases page, look at it, and publish it as the latest release. From then on it is offered.

A published release that turns out bad is answered by a newer version. Deleting it only stops further copies from taking it.

## What the workflow does

| Step | It stops when |
|---|---|
| Version | The tag and the program do not say the same |
| Tests | The fast suite fails |
| Linux | A program needs a library that no desktop is sure to have |
| macOS | `Vlad.app` is not sealed, does not tell the version, or needs a library that macOS does not have |
| Windows | A program needs a library that no Windows is sure to have |
| Servers | `vlad` for servers needs a library, does not start on an old processor, or does not install, open a terminal that answers, draw `vlad tui` and uninstall on Debian 12, Ubuntu 22.04 and Alpine, on x86-64 and ARM64 |
| List | `CHANGELOG.md` has no section for the version |
| Containers | Installing, drawing a frame, opening a terminal or uninstalling fails on Ubuntu 24.04, Fedora or Arch |
| Mac installer | Installing, drawing a frame, opening a terminal or uninstalling fails on macOS 15, a foreign `Vlad.app` is touched, or something carries `com.apple.quarantine` |
| Windows installer | Installing, a terminal that answers or uninstalling fails, or a program does not show the version |
| Sign | The secret `VLAD_RELEASE_KEY` is missing, or its public half is not compiled in |
| Draft | GitHub refuses |

The secret is given to the signing step alone. GitHub attests where the files were built:
`gh attestation verify vlad-linux-x86_64.tar.gz --repo guiwohl/vlad`.

## What a release holds

| File | For |
|---|---|
| `vlad-linux-x86_64.tar.gz` | `bin/vlad`, `bin/vlad-window` and `share/` |
| `vlad-macos-arm64.tar.gz` | `Vlad.app`, signed ad hoc, never notarised |
| `vlad-windows-x86_64.zip` | `bin/vlad.exe` and `bin/vlad-window.exe`, without a signature of Microsoft |
| `vlad-linux-x86_64-server.tar.gz`, `vlad-linux-arm64-server.tar.gz` | `bin/vlad` alone, linked with musl, for servers |
| `latest.json`, `latest.json.sig` | What Vlad reads: version, date, what is new, and the size and SHA-256 of each file |
| `SHA256SUMS` | What the installer reads |

The window needs AVX2 and glibc 2.39, because it uses the libraries of the desktop. `vlad` alone needs neither: built for a
plain processor (`BLOOD_CPU=generic`) with musl inside, one file runs on every Linux of its processor. The names of the
other archives never change, because every installed copy looks for its own name in `latest.json`.

wgpu-native is linked into `vlad-window`, because no distribution ships it. Everything else comes from the system.
