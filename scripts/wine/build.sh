#!/bin/sh
PACKAGE=wine
VERSION=12.0-rc3
STAGING=v12.0-rc3
. "$(dirname "$0")/../common.sh"

install $WINE_DEPS
setup_cache
fix_perl

wget -qO- --no-check-certificate \
    "https://dl.winehq.org/wine/source/12.0/wine-$VERSION.tar.xz" | tar -xJ
git clone --depth 1 --branch "$STAGING" https://github.com/wine-staging/wine-staging
cd wine-staging
python3 ./staging/patchinstall.py DESTDIR="../wine-$VERSION/" --all -W server-Stored_ACLs
cd "../wine-$VERSION"

build_wine --with-wayland
