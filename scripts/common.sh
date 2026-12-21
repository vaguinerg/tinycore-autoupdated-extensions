#!/bin/sh
# Shared setup for every package. Sourced by scripts/<package>/build.sh,
# which only sets PACKAGE, its version, its deps and its build commands.
# Runs inside the docker-tinycore image; $1 of build.sh is the -march value.
set -eu

MARCH=${1:?usage: build.sh <march>}
export MARCH
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
JOBS=$(nproc 2>/dev/null || echo 4)

# TinyCore release the docker image and the mirror must agree on.
# The fake uname below exists because tce-load expands alsa-modules-KERNEL.tcz
# from `uname -r`: if this kernel does not exist in the mirror's repo,
# tce-load aborts before installing anything (the 16.x -> 17.x breakage).
TC_RELEASE=17.1
TC_KERNEL=6.18.35-tinycore64
LLVM_MINGW=20261215
SCCACHE=0.22.0

if [ -f /usr/share/doc/tc/release.txt ]; then
    tc_version=$(cat /usr/share/doc/tc/release.txt)
    case "$tc_version" in
        "$TC_RELEASE"|"${TC_RELEASE%.*}".*) ;;
        *) echo "ERROR: docker image is TinyCore $tc_version, scripts expect $TC_RELEASE."
           echo "Update TC_RELEASE/TC_KERNEL in scripts/common.sh together."
           exit 1 ;;
    esac
fi

echo "Building $PACKAGE with -march=$MARCH (TinyCore $TC_RELEASE, kernel $TC_KERNEL)"
echo http://mirror.math.princeton.edu/pub/tinycorelinux/ > /opt/tcemirror

sudo rm -f /bin/uname
sudo tee /bin/uname > /dev/null <<EOF
#!/bin/busybox ash
case "\$1" in
    -r) echo "$TC_KERNEL" ;;
    -m) echo "x86_64" ;;
    -s) echo "Linux" ;;
    -v) echo "#1 SMP PREEMPT_DYNAMIC" ;;
    *)  echo "$TC_KERNEL" ;;
esac
EOF
sudo chmod +x /bin/uname

# Aggressive flags (see README). Wine/browsers use the -O3 variant:
# -Ofast is known broken there.
OPTFLAGS="-Ofast -march=$MARCH -fmerge-all-constants -fno-semantic-interposition -ftree-vectorize -fipa-pta -funroll-loops -floop-nest-optimize"
OPTFLAGS_O3="-O3 -march=$MARCH -fmerge-all-constants -fno-semantic-interposition -ftree-vectorize -fipa-pta -funroll-loops -floop-nest-optimize"

install() { tce-load -lwi "$@"; }

# Compiler cache for every build. The workflow mounts .cache/sccache at
# /cache/sccache and persists it with actions/cache; without the mount
# (local run) it just caches inside the workdir for that run.
setup_cache() {
    mkdir -p /tmp/bin "${SCCACHE_DIR:=/cache/sccache}" 2>/dev/null || SCCACHE_DIR=$WORKDIR/sccache
    mkdir -p "$SCCACHE_DIR"
    wget -qO- --no-check-certificate \
        "https://github.com/mozilla/sccache/releases/download/v$SCCACHE/sccache-v$SCCACHE-x86_64-unknown-linux-musl.tar.gz" \
        | tar -xz --strip-components=1 -C /tmp/bin "sccache-v$SCCACHE-x86_64-unknown-linux-musl/sccache"
    chmod +x /tmp/bin/sccache
    SCCACHE_CACHE_SIZE=${SCCACHE_CACHE_SIZE:-2G}
    CC="sccache gcc" CXX="sccache g++" RUSTC_WRAPPER=sccache
    PATH="/tmp/bin:$PATH"
    export SCCACHE_DIR SCCACHE_CACHE_SIZE CC CXX RUSTC_WRAPPER PATH
}

WORKDIR=$(mktemp -d)
cd "$WORKDIR"

# package_tcz <staging-dir> <name> [extra mksquashfs args...]
# Refuses to package an empty tree, so a failed build can never
# deliver an empty .tcz artifact again.
package_tcz() {
    src=$1; name=$2; shift 2
    if [ -z "$(find "$src" -type f | head -n 1)" ]; then
        echo "ERROR: $src is empty, refusing to package $name.tcz"
        exit 1
    fi
    mksquashfs "$src" "/tmp/$name.tcz" -noappend "$@"
    sudo submitqc --nonet --blocksize=65536 "/tmp/$name.tcz" || echo "submitqc warnings ignored"
    mkdir -p /output
    mv -f "/tmp/$name.tcz" "/output/$name.tcz"
    ls -lh "/output/$name.tcz"
    sccache --show-stats 2>/dev/null | head -20 || true
}

# Mozilla/UXP builds want GNU tar/xz in /bin and gcc libs under /usr/lib.
fix_moz_env() {
    sudo rm -f /bin/tar /usr/bin/xz
    sudo cp /usr/local/bin/tar /bin/tar
    sudo cp /usr/local/bin/xz /bin/xz
    [ -e /usr/lib/gcc ] || sudo ln -s /usr/local/lib/gcc /usr/lib/gcc
}

# Wine staging/autogen hardcode /usr/bin/perl (shebang of tools/make_requests).
fix_perl() { sudo cp /usr/local/bin/perl /usr/bin/perl; }

fetch_llvm_mingw() {
    wget -qO- --no-check-certificate \
        "https://github.com/mstorsjo/llvm-mingw/releases/download/$LLVM_MINGW/llvm-mingw-$LLVM_MINGW-ucrt-ubuntu-22.04-x86_64.tar.xz" | tar -xJ -C "$WORKDIR"
    PATH="$WORKDIR/llvm-mingw-$LLVM_MINGW-ucrt-ubuntu-22.04-x86_64/bin:$PATH"
    export PATH
}

WINE_DEPS="alsa-dev autoconf bash binutils clang compiletc coreutils ffmpeg7-dev fontconfig-dev freetype-dev gettext-dev git gnutls38-dev gstreamer-dev gst-plugins-base-dev krb5-dev libgphoto2-dev libpcap-dev libpulseaudio libusb-dev libva22-dev libvulkan-dev libXext-dev libxshmfence-dev openal-dev ocl-icd-dev opencl-headers openssl-dev pcsc-lite-dev perl5 pulseaudio-dev python3.14 sane-dev sdl2-dev squashfs-tools sstrip submitqc unixODBC-dev Xorg-7.7-3d-dev"

# build_wine <extra configure args...> ; run from the wine source dir.
build_wine() {
    # ca-certificates live under /usr/local in TinyCore.
    sed -i 's#/etc/ssl/certs/ca-certificates.crt#/usr/local/etc/ssl/certs/ca-certificates.crt#' dlls/crypt32/unixlib.c
    sed -i 's#/usr/share/ca-certificates/ca-bundle.crt#/usr/local/etc/ssl/ca-bundle.crt#' dlls/crypt32/unixlib.c
    fix_perl
    [ -e /lib64 ] || sudo ln -s /lib /lib64
    [ -e /usr/lib/gcc ] || sudo ln -s /usr/local/lib/gcc /usr/lib/gcc
    fetch_llvm_mingw
    CFLAGS=$OPTFLAGS_O3 CXXFLAGS=$OPTFLAGS_O3 LDFLAGS="-Wl,-O2,--as-needed,--sort-common" \
        ./configure --prefix=/usr/local --libdir=/usr/local/lib --localstatedir=/var \
            --enable-archs=i386,x86_64 --disable-win16 --disable-tests "$@"
    # Wine's Makefiles hardcode -g -O2 for the PE parts.
    find . -name Makefile -type f -exec sed -i "s/-g -O2/-O3 -march=$MARCH/g" {} +
    make -j"$JOBS"
    make install DESTDIR=/tmp/wine-root
    find /tmp/wine-root -type f -exec strip -s {} + 2>/dev/null || true
    find /tmp/wine-root -type f -exec x86_64-w64-mingw32-strip -s {} + 2>/dev/null || true
    find /tmp/wine-root -type f -exec i686-w64-mingw32-strip -s {} + 2>/dev/null || true
    find /tmp/wine-root -name '*.a' -delete
    package_tcz /tmp/wine-root "$PACKAGE" \
        -e usr/local/bin/winegcc -e usr/local/bin/wineg++ -e usr/local/bin/winecpp \
        -e usr/local/bin/function_grep.pl -e usr/local/include -e usr/local/share/man
}
