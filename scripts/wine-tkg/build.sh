#!/bin/sh
PACKAGE=wine-tkg
# Kron4ek's tree tracks Wine development (12.0-rc2 at last check); build master.
. "$(dirname "$0")/../common.sh"

install $WINE_DEPS
setup_cache

git clone --depth 1 --recurse-submodules --shallow-submodules https://github.com/Kron4ek/wine-tkg
cd wine-tkg

build_wine --with-wayland
