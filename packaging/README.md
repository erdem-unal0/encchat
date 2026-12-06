# Release packaging

This directory holds the per-platform packaging used by
[`.github/workflows/release.yml`](../.github/workflows/release.yml).

## What a release contains

| Artifact | Built by |
| --- | --- |
| `encchat-<version>-windows-x64-setup.exe` | `packaging/windows/encchat.iss` (Inno Setup 6) |
| `encchat_<version>_amd64.deb` | `packaging/linux/package.sh` |
| `encchat-<version>-linux-x86_64.tar.gz` | `packaging/linux/package.sh` |
| `encchat-<version>-macos-universal.pkg` | `packaging/macos/package.sh` (unsigned) |
| `encchat-<version>-macos-universal.tar.gz` | `packaging/macos/package.sh` |
| `encchat-web-<version>.tar.gz` | the `web` job in the release workflow |
| `SHA256SUMS` | the `release` job |

## Publishing a release

The workflow creates a **draft** release on every matching tag. Nothing is
published until a maintainer reviews the draft and presses **Publish**.

Edit [`RELEASE_NOTES.md`](RELEASE_NOTES.md) before tagging; the workflow replaces
every `@VERSION@` with the workspace version.

1. Bump `version` in the root `Cargo.toml` and `web/package.json`, then commit.
2. Make sure `main` is green **and the release workflow is already on `main`**
   (a tag on a commit that predates this workflow will not trigger it).
3. Create and push the tag:

   ```sh
   git tag v0.1.0
   git push origin v0.1.0
   ```

4. Wait for the `release` workflow, open the draft release, check the artifacts
   and notes, then publish it.

If a build fails, fix it, then delete and re-create the tag:

```sh
git push origin :v0.1.0
git tag -f v0.1.0
git push origin v0.1.0
```

The tag must exactly match the workspace version (`v` + `version`). The
`version` job fails the run otherwise.

> [!NOTE]
> GitHub only accepts workflow-file changes from tokens with the `workflow`
> scope. If `git push` is rejected after adding this workflow, refresh the
> GitHub CLI once:
>
> ```sh
> gh auth refresh -h github.com -s workflow
> ```

## Building artifacts locally

Linux (on any Debian-like host):

```sh
cargo build --release -p encchat-cli -p encchat-server
bash packaging/linux/package.sh 0.1.0
```

macOS (both targets, then `lipo`):

```sh
rustup target add aarch64-apple-darwin x86_64-apple-darwin
cargo build --release --target aarch64-apple-darwin -p encchat-cli -p encchat-server
cargo build --release --target x86_64-apple-darwin  -p encchat-cli -p encchat-server
bash packaging/macos/package.sh 0.1.0
```

Windows (PowerShell, after a release build):

```powershell
choco install innosetup -y
.\packaging\windows\package.ps1 -Version 0.1.0
```

Artifacts land in `dist/` (git-ignored).

## Signing

Nothing is signed yet. The Windows installer and both macOS artifacts will
trigger SmartScreen/Gatekeeper warnings. Code signing, macOS notarization, and
reproducible builds are future work; do not describe a release as signed until
that changes.
