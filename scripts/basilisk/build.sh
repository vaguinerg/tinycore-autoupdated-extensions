#!/bin/sh
PACKAGE=basilisk
VERSION=v2026.11.01
# UXP commit this Basilisk release was built against (release notes).
UXP=6b18be917d
. "$(dirname "$0")/../common.sh"

install alsa-dev binutils cairo-dev cairomm-dev clang compiletc coreutils ffmpeg7-dev gtk3-dev hunspell-dev node perl5 pixman-dev python python-dev readline-dev squashfs-tools sstrip submitqc tar xz yasm zip Xorg-7.7-3d-dev gstreamer
fix_moz_env

wget -qO- --no-check-certificate \
    "https://repo.palemoon.org/Basilisk-Dev/Basilisk/archive/$VERSION.tar.gz" | tar -xz
wget -qO- --no-check-certificate \
    "https://repo.palemoon.org/MoonchildProductions/UXP/archive/$UXP.tar.gz" | tar -xz --strip-components=1 -C basilisk/platform
cp "$SCRIPT_DIR/mozconfig" basilisk/.mozconfig
cd basilisk
./mach build
./mach package

staging=$(mktemp -d)
mkdir -p "$staging/usr/local"
tar -xJf obj-x86_64-pc-linux-gnu/dist/*.tar.xz -C "$staging/usr/local"
find "$staging/usr/local/basilisk" -maxdepth 1 -type f -exec sstrip -z {} + 2>/dev/null || true
package_tcz "$staging" basilisk
