#!/usr/bin/env bash
# Build the Linux release artifacts from target/release.
#
# Usage: packaging/linux/package.sh <version>
#
# Produces, in ./dist:
#   encchat-<version>-linux-x86_64.tar.gz
#   encchat_<version>_amd64.deb
set -euo pipefail

version="${1:?usage: package.sh <version>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
bin="$root/target/release"
dist="$root/dist"
name="encchat-${version}-linux-x86_64"
stage="$dist/$name"
deb_root="$dist/deb-root"
arch="$(dpkg --print-architecture)"

for file in encchat encchat-server; do
  test -x "$bin/$file" || {
    echo "missing $bin/$file; run: cargo build --release -p encchat-cli -p encchat-server" >&2
    exit 1
  }
done

glibc_version="$(
  for file in encchat encchat-server; do
    if command -v objdump >/dev/null 2>&1; then
      objdump -T "$bin/$file" | grep -o 'GLIBC_[0-9][0-9.]*' || true
    fi
  done | sed 's/^GLIBC_//' | sort -Vu | tail -n1
)"
depends="libc6"
if [ -n "$glibc_version" ]; then
  depends="$depends (>= $glibc_version)"
fi

rm -rf "$stage" "$deb_root"
mkdir -p "$stage" "$deb_root/DEBIAN" \
  "$deb_root/usr/bin" "$deb_root/usr/share/doc/encchat"

install -m755 "$bin/encchat" "$stage/encchat"
install -m755 "$bin/encchat-server" "$stage/encchat-server"
install -m644 "$root/README.md" "$stage/README.md"
install -m644 "$root/LICENSE-MIT" "$stage/LICENSE-MIT"
install -m644 "$root/LICENSE-APACHE" "$stage/LICENSE-APACHE"
strip "$stage/encchat" "$stage/encchat-server"

tar -C "$dist" -czf "$dist/$name.tar.gz" "$name"

install -m755 "$bin/encchat" "$deb_root/usr/bin/encchat"
install -m755 "$bin/encchat-server" "$deb_root/usr/bin/encchat-server"
install -m644 "$root/README.md" "$deb_root/usr/share/doc/encchat/README.md"
install -m644 "$root/LICENSE-MIT" "$deb_root/usr/share/doc/encchat/LICENSE-MIT"
install -m644 "$root/LICENSE-APACHE" "$deb_root/usr/share/doc/encchat/LICENSE-APACHE"
strip "$deb_root/usr/bin/encchat" "$deb_root/usr/bin/encchat-server"

cat >"$deb_root/DEBIAN/control" <<EOF
Package: encchat
Version: $version
Section: net
Priority: optional
Architecture: $arch
Depends: $depends
Maintainer: Erdem Ünal <132075229+erdem-unal0@users.noreply.github.com>
Homepage: https://github.com/erdem-unal0/encchat
Description: End-to-end encrypted 1:1 chat over a blind relay
 encchat is a self-hosted, end-to-end encrypted chat client and relay.
 It ships the encchat terminal client and the encchat-server blind relay.
 Nothing is stored by the relay, and the shared key never leaves the clients.
EOF

dpkg-deb --build --root-owner-group "$deb_root" "$dist/encchat_${version}_${arch}.deb"

rm -rf "$stage" "$deb_root"
ls -lh "$dist/$name.tar.gz" "$dist/encchat_${version}_${arch}.deb"
