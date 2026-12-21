#!/bin/sh
PACKAGE=palemoon
VERSION=35.1.0_Release
UXP=RB_20261208
. "$(dirname "$0")/../common.sh"

install alsa-dev binutils cairo-dev cairomm-dev clang compiletc coreutils ffmpeg7-dev gtk3-dev hunspell-dev node perl5 pixman-dev python python-dev readline-dev squashfs-tools sstrip submitqc tar xz yasm zip Xorg-7.7-3d-dev gstreamer
fix_moz_env

wget -qO- --no-check-certificate \
    "https://repo.palemoon.org/MoonchildProductions/Pale-Moon/archive/$VERSION.tar.gz" | tar -xz
wget -qO- --no-check-certificate \
    "https://repo.palemoon.org/MoonchildProductions/UXP/archive/$UXP.tar.gz" | tar -xz --strip-components=1 -C pale-moon/platform
cp "$SCRIPT_DIR/mozconfig" pale-moon/.mozconfig
cd pale-moon
./mach build
./mach package

# Reuse the TinyCore palemoon.tcz layout (desktop files etc.), swap in our build.
cd "$WORKDIR"
wget -q "http://mirror.math.princeton.edu/pub/tinycorelinux/${TC_RELEASE%.*}.x/x86_64/tcz/palemoon.tcz"
unsquashfs -d template palemoon.tcz
rm -rf template/usr/local/palemoon
tar -xJf pale-moon/obj-x86_64-pc-linux-gnu/dist/*.tar.xz -C template/usr/local
find template/usr/local/palemoon -maxdepth 1 -type f -exec sstrip -z {} + 2>/dev/null || true
package_tcz template palemoon
