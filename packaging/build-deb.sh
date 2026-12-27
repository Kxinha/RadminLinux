#!/usr/bin/env bash
# Copyright (C) 2026 Kxinha. This credit must be kept, see the end of LICENSE.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Builds the radmin-linux .deb (code only; the VM image is shipped separately,
# from the GitHub Release). Mirrors the .rpm layout. Needs: dpkg-deb.
set -euo pipefail
SELF="$(cd "$(dirname "$0")/.." && pwd)"
VER="${VER:-0.9.3}"
OUT="${1:-$SELF/packaging/dist}"
command -v dpkg-deb >/dev/null || { echo "need dpkg-deb (install dpkg)"; exit 1; }

STAGE="$(mktemp -d)"; trap 'rm -rf "$STAGE"' EXIT
PKG="$STAGE/radmin-linux"
mkdir -p "$PKG/DEBIAN" "$PKG/usr/share/radmin-linux/vm" \
         "$PKG/usr/bin" "$PKG/usr/share/applications"

# ---- code ----
cp -r "$SELF/app" "$SELF/shim" "$SELF/agent" "$PKG/usr/share/radmin-linux/"
find "$PKG/usr/share/radmin-linux" -name __pycache__ -type d -exec rm -rf {} + 2>/dev/null || true
install -m644 "$SELF/env.sh" "$SELF/OPENRAD_VERSION" "$PKG/usr/share/radmin-linux/"
install -Dm644 "$SELF/packaging/polkit/49-radmin-linux-openrad.rules.in" \
        "$PKG/usr/share/radmin-linux/packaging/polkit/49-radmin-linux-openrad.rules.in"
install -m755 "$SELF/preflight.sh" "$SELF/radmin-linux.sh" "$SELF/uninstall.sh" \
        "$SELF/deploy-agent.sh" "$SELF/install.sh" "$SELF/build-vm.sh" \
        "$PKG/usr/share/radmin-linux/"
install -m755 "$SELF/vm/"*.sh "$PKG/usr/share/radmin-linux/vm/"
ln -s /usr/share/radmin-linux/radmin-linux.sh "$PKG/usr/bin/radmin-linux"
install -m644 "$SELF/packaging/radmin-linux.desktop" "$PKG/usr/share/applications/"
for sz in 16 22 24 32 48 64 128 256; do
  install -Dm644 "$SELF/assets/radmin-linux-$sz.png" \
    "$PKG/usr/share/icons/hicolor/${sz}x${sz}/apps/radmin-linux.png"
done

# ---- control ----
cat > "$PKG/DEBIAN/control" <<CTRL
Package: radmin-linux
Version: $VER
Section: net
Priority: optional
Architecture: all
Depends: python3, python3-venv, python3-pip, curl, iproute2, pkexec | policykit-1
Suggests: qemu-system-x86, qemu-utils, zstd, network-manager, socat, tigervnc-viewer
Maintainer: gabrielmf1998 <110578985+gabrielmf1998@users.noreply.github.com>
Homepage: https://github.com/Kxinha/RadminLinux
Description: Radmin VPN on Linux (native OpenRad engine or a headless VM)
 Radmin VPN (Linux) drives the real Radmin VPN running inside a tiny headless
 Windows VM (1 GB RAM / 1 CPU), from a native Qt front-end. The user never
 opens the VM: the app powers it on/off, shows the mesh, connects/disconnects
 and self-heals. The VM image is provided separately (it is large and carries state).
CTRL

# ---- postinst ----
cat > "$PKG/DEBIAN/postinst" <<'POST'
#!/bin/sh
set -e
echo "Radmin-Linux installed. Finish the per-user setup with:"
echo "  /usr/share/radmin-linux/install.sh      (native engine, OpenRad)"
echo "  or RADMIN_ENGINE=vm /usr/share/radmin-linux/install.sh /path/to/radmin-linux-base.qcow2.zst"
echo "then launch it from the menu, or run: radmin-linux"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q /usr/share/icons/hicolor || true
exit 0
POST
chmod 755 "$PKG/DEBIAN/postinst"

mkdir -p "$OUT"
DEB="$OUT/radmin-linux_${VER}_all.deb"
dpkg-deb --build --root-owner-group "$PKG" "$DEB"
echo "DEB: $DEB"
ls -la "$DEB"
