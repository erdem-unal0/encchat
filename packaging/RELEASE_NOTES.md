# encchat v@VERSION@

First public release of **encchat**: self-hosted, end-to-end encrypted 1:1 chat
over a blind relay, usable from a terminal or a browser.

You and one other person share a 24-word mnemonic out of band. The relay only
ever sees a 16-byte room id and opaque ciphertext: no accounts, no message logs,
no plaintext, and no key.

## Downloads

| Platform | File | Notes |
| --- | --- | --- |
| Windows x64 | `encchat-@VERSION@-windows-x64-setup.exe` | Per-user installer, unsigned |
| Linux x86_64 | `encchat_@VERSION@_amd64.deb` | Debian/Ubuntu package |
| Linux x86_64 | `encchat-@VERSION@-linux-x86_64.tar.gz` | Portable archive |
| macOS (universal) | `encchat-@VERSION@-macos-universal.tar.gz` | Apple Silicon + Intel, **untested** |
| macOS (universal) | `encchat-@VERSION@-macos-universal.pkg` | Unsigned, **untested** |
| Web client | `encchat-web-@VERSION@.tar.gz` | Static bundle; serve it yourself |

The Windows, Linux and macOS packages each include both `encchat` (the
terminal client) and `encchat-server` (the blind relay).

## Install

### Windows x64

1. Download and run `encchat-@VERSION@-windows-x64-setup.exe`.
2. The installer is per-user (no admin prompt) and installs to
   `%LOCALAPPDATA%\Programs\encchat`. It offers to add the `bin` directory to
   your user `PATH`; leave that task checked unless you prefer to run the
   binaries by full path.
3. Open a **new** terminal (so the updated `PATH` is visible) and run:

   ```powershell
   encchat --help
   ```

> [!WARNING]
> The Windows installer is not code-signed. SmartScreen may show
> "Windows protected your PC"; choose **More info → Run anyway** only if you
> trust the build. You can inspect the source and build it yourself.

### Linux x86_64

The `.deb` was built on Ubuntu 22.04 (glibc 2.35 or newer):

```sh
sudo apt install ./encchat_@VERSION@_amd64.deb
```

Or use the archive:

```sh
tar -xzf encchat-@VERSION@-linux-x86_64.tar.gz
sudo install -m755 encchat-@VERSION@-linux-x86_64/encchat \
  encchat-@VERSION@-linux-x86_64/encchat-server /usr/local/bin/
```

### macOS (universal) — not tested

> [!WARNING]
> **This build has not been run on real Mac hardware.** It is provided as-is.
> The binaries and package are unsigned, so Gatekeeper will warn or block them.
> If you need reliability on macOS, build from source until someone validates
> and signs a release.

```sh
tar -xzf encchat-@VERSION@-macos-universal.tar.gz
cd encchat-@VERSION@-macos-universal
./install.sh                      # installs to /usr/local/bin; use sudo if needed
# or, without root:
PREFIX="$HOME/.local" ./install.sh
```

Or install the package:

```sh
sudo installer -pkg encchat-@VERSION@-macos-universal.pkg -target /
```

If macOS quarantines the download, right-click the `.pkg` and choose **Open**,
or clear the attribute on the archive before extracting:

```sh
xattr -dr com.apple.quarantine encchat-@VERSION@-macos-universal.tar.gz
```

### Web client

`encchat-web-@VERSION@.tar.gz` is a static Vite build with relative asset
paths. Extract it behind any web server and serve it over HTTPS:

```sh
mkdir -p /var/www/encchat
tar -xzf encchat-web-@VERSION@.tar.gz -C /var/www/encchat
```

Because the browser downloads the code that handles the key, serve the web
client only from a host you trust, over HTTPS, and put the relay behind
`wss://` on the same or another trusted host. Use the CLI when that trust model
is not acceptable.

## First room

Generate a key, start a relay, and connect two clients:

```sh
encchat keygen
encchat-server                     # listens on 127.0.0.1:8787
encchat chat --server ws://127.0.0.1:8787 --mnemonic "<24 words>"
```

`encchat-server` binds `127.0.0.1` by default. For a remote relay, put it behind
a TLS-terminating reverse proxy and use `wss://` from the clients. Do not expose
a plaintext relay to the internet.

## Verify the download

```sh
sha256sum -c SHA256SUMS           # Linux
shasum -a 256 -c SHA256SUMS       # macOS
```

## What is in this release

- Noise `XXpsk0` handshake + Double Ratchet (forward secrecy and
  post-compromise security), XChaCha20-Poly1305, Argon2id at-rest encryption.
- Blind WebSocket relay with an in-memory TTL mailbox; no disk, accounts or
  history.
- IRC-style terminal client with a full-screen UI, themes, configurable layout,
  key bindings, nicknames, and an encrypted local store.
- Browser client compiled from the same Rust core through WASM, with a
  settings page, portable appearance profiles, and encrypted local state.

## Known limitations

- 1:1 only; no group chat, files, voice/video, or cross-device history sync.
- The protocol and on-disk formats are not frozen; state files may need to be
  recreated across breaking releases.
- No third-party security audit. Treat this as a usable preview, not a
  production messenger.
- Windows and macOS artifacts are unsigned. The macOS build is untested.
- The relay sees room id, device ids, message sizes, and timing. See
  [`docs/threat-model.md`](https://github.com/erdem-unal0/encchat/blob/main/docs/threat-model.md).

## License

MIT OR Apache-2.0. See the bundled `LICENSE-MIT` and `LICENSE-APACHE`.
