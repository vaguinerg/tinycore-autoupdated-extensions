#!/bin/sh
PACKAGE=micropython
VERSION=1.29.0
. "$(dirname "$0")/../common.sh"

install compiletc curl jq libffi-dev openssl python3.14 squashfs-tools sstrip submitqc upx
setup_cache

wget -qO- --no-check-certificate \
    "https://github.com/micropython/micropython/releases/download/v$VERSION/micropython-$VERSION.tar.xz" | tar -xJ
cd "micropython-$VERSION/ports/unix"
sed -i '/^COPT ?= -Os$/d; s/-Os//g' Makefile
# First plain make, then clean: passing CFLAGS on a virgin tree errors out.
make -j"$JOBS"
make clean
CFLAGS="$OPTFLAGS -flto" CXXFLAGS="$OPTFLAGS -flto" \
LDFLAGS="-Wl,-O2,--as-needed,--sort-common -flto -fuse-linker-plugin" \
    make V=1 -j"$JOBS"

staging=$(mktemp -d)
mkdir -p "$staging/usr/local/bin"
mv build-standard/micropython "$staging/usr/local/bin/"
sstrip -z "$staging/usr/local/bin/micropython"
package_tcz "$staging" micropython
