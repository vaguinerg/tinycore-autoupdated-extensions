#!/bin/sh
PACKAGE=wine-cachyos
BRANCH=cachyos_11.0_20261203/main
. "$(dirname "$0")/../common.sh"

install $WINE_DEPS weston-dev

git clone --depth 1 --branch "$BRANCH" https://github.com/CachyOS/wine-cachyos.git
cd wine-cachyos
sudo cp /usr/local/bin/perl /usr/bin/perl
./autogen.sh

build_wine --with-x
