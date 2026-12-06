#!/usr/bin/env bash
# Build unsigned macOS release artifacts from the two per-architecture builds.
#
# Usage: packaging/macos/package.sh <version>
#
# Expects both targets to be built:
#   cargo build --release --target aarch64-apple-darwin -p encchat-cli -p encchat-server
#   cargo build --release --target x86_64-apple-darwin  -p encchat-cli -p encchat-server
#
# Produces, in ./dist:
#   encchat-<version>-macos-universal.tar.gz
#   encchat-<version>-macos-universal.pkg   (unsigned)
set -euo pipefail

version="${1:?usage: package.sh <version>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
dist="$root/dist"
name="encchat-${version}-macos-universal"
stage="$dist/$name"
universal="$dist/macos-universal"
pkg_root="$dist/macos-pkgroot"

arm="$root/target/aarch64-apple-darwin/release"
intel="$root/target/x86_64-apple-darwin/release"

for file in encchat encchat-server; do
  test -x "$arm/$file" || {
    echo "missing $arm/$file; build the aarch64-apple-darwin target first" >&2
    exit 1
  }
  test -x "$intel/$file" || {
    echo "missing $intel/$file; build the x86_64-apple-darwin target first" >&2
    exit 1
  }
done

rm -rf "$stage" "$universal" "$pkg_root"
mkdir -p "$stage" "$universal" "$pkg_root/usr/local/bin" \
  "$pkg_root/usr/local/share/doc/encchat"

for file in encchat encchat-server; do
  lipo -create "$arm/$file" "$intel/$file" -output "$universal/$file"
  strip "$universal/$file"
done

install -m755 "$universal/encchat" "$stage/encchat"
install -m755 "$universal/encchat-server" "$stage/encchat-server"
install -m644 "$root/README.md" "$stage/README.md"
install -m644 "$root/LICENSE-MIT" "$stage/LICENSE-MIT"
install -m644 "$root/LICENSE-APACHE" "$stage/LICENSE-APACHE"

cat >"$stage/install.sh" <<'EOF'
#!/bin/sh
# Copy the encchat binaries into $PREFIX/bin (default: /usr/local/bin).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
prefix="${PREFIX:-/usr/local}"
install -d "$prefix/bin"
install -m755 "$here/encchat" "$here/encchat-server" "$prefix/bin/"
echo "installed to $prefix/bin; ensure it is on your PATH"
EOF
chmod 755 "$stage/install.sh"

cat >"$stage/README-macos.txt" <<'EOF'
encchat macOS binaries (universal: Apple Silicon + Intel)

These binaries are unsigned and have not been tested on real Mac hardware yet.
Gatekeeper may block them.

For the archive, if macOS quarantined the download, clear it first:

    xattr -dr com.apple.quarantine .
    ./install.sh

Otherwise just run:

    ./install.sh

If /usr/local is not writable, use `sudo ./install.sh` or install into your
home directory with `PREFIX="$HOME/.local" ./install.sh`.

For the .pkg, right-click it and choose Open, or use:

    sudo installer -pkg encchat-*-macos-universal.pkg -target /

Review the code before trusting a prebuilt binary. See README.md.
EOF

tar -C "$dist" -czf "$dist/$name.tar.gz" "$name"

install -m755 "$universal/encchat" "$pkg_root/usr/local/bin/encchat"
install -m755 "$universal/encchat-server" "$pkg_root/usr/local/bin/encchat-server"
install -m644 "$root/README.md" "$pkg_root/usr/local/share/doc/encchat/README.md"
install -m644 "$root/LICENSE-MIT" "$pkg_root/usr/local/share/doc/encchat/LICENSE-MIT"
install -m644 "$root/LICENSE-APACHE" "$pkg_root/usr/local/share/doc/encchat/LICENSE-APACHE"

pkgbuild \
  --root "$pkg_root" \
  --identifier "dev.encchat.cli" \
  --version "$version" \
  --ownership recommended \
  --install-location "/" \
  "$dist/encchat-${version}-macos-universal.pkg"

rm -rf "$stage" "$universal" "$pkg_root"
ls -lh "$dist/$name.tar.gz" "$dist/encchat-${version}-macos-universal.pkg"
