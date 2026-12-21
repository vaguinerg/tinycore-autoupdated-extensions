#!/bin/sh
PACKAGE=wine-cachyos
BRANCH=cachyos_11.0_20261203/main
. "$(dirname "$0")/../common.sh"

install $WINE_DEPS
setup_cache

git clone --depth 1 --branch "$BRANCH" https://github.com/CachyOS/wine-cachyos.git
cd wine-cachyos
fix_perl
./autogen.sh

build_wine --with-x
