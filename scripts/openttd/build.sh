#!/bin/sh
PACKAGE=openttd
VERSION=16.0
. "$(dirname "$0")/../common.sh"

install cmake compiletc curl-dev icu79-dev fontconfig-dev freetype-dev git liblzma-dev opus-dev \
    sdl2-dev squashfs-tools sstrip submitqc Xorg-7.7-3d-dev
setup_cache

git clone --depth 1 --branch "$VERSION" https://github.com/OpenTTD/OpenTTD
CFLAGS="$OPTFLAGS -flto" CXXFLAGS="$OPTFLAGS -flto" \
LDFLAGS="-Wl,-O2,--as-needed,--sort-common -flto -fuse-linker-plugin" \
    cmake -DCMAKE_BUILD_TYPE=Release -S OpenTTD -B build
cmake --build build -j"$JOBS"
DESTDIR=/tmp/openttd-root cmake --install build

sstrip -z /tmp/openttd-root/usr/local/games/openttd
mkdir -p /tmp/openttd-root/usr/local/bin
mv /tmp/openttd-root/usr/local/games/openttd /tmp/openttd-root/usr/local/bin/
rm -rf /tmp/openttd-root/usr/local/games
package_tcz /tmp/openttd-root openttd
