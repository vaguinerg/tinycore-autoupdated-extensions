#!/bin/sh
PACKAGE=librewolf
# Source repo tracks the latest release (162.0.1-1 at last check); build main.
. "$(dirname "$0")/../common.sh"

install alsa-dev autoconf bash binutils boost-1.92-dev cbindgen clang compiletc coreutils \
    curl findutils fontconfig-dev freetype-dev ffmpeg7-dev gettext-dev git gnutls38-dev \
    gstreamer-dev gst-plugins-base-dev gtk3-dev krb5-dev libaom-dev libdrm-dev libEGL-dev \
    libevent-dev libffi-dev libgphoto2-dev libjpeg-turbo-dev libpcap-dev libpng-dev \
    libpulseaudio libusb-dev libva22-dev libvpx113-dev libvulkan-dev libwebp1-dev \
    libxshmfence-dev libXext-dev nasm node nspr-dev nss-dev openal-dev opencl-headers \
    openssl-dev patchelf pcsc-lite-dev perl5 pixman-dev pulseaudio-dev python3.14 \
    rust sane-dev sdl2-dev squashfs-tools sstrip submitqc tar unixODBC-dev xz \
    Xorg-7.7-3d-dev p7zip gnupg
fix_moz_env
sudo cp /usr/local/bin/perl /usr/bin/perl
[ -e /lib64 ] || sudo ln -s /lib /lib64
[ -e /etc/ssl ] || sudo ln -s /usr/local/etc/ssl /etc/ssl
python3 -m ensurepip
python3 -m pip install pyyaml

git clone --depth 1 --recurse-submodules --shallow-submodules \
    https://gitlab.com/librewolf-community/browser/source.git librewolf-source
cd librewolf-source
make dir
cd librewolf-*/
sed -i 's/^ac_add_options --enable-bootstrap/#&/; s/^ac_add_options --enable-optimize/#&/' mozconfig
cat >> mozconfig <<EOF

ac_add_options --enable-optimize="-O3 -march=$MARCH"
ac_add_options --disable-debug-symbols
ac_add_options --disable-elf-hack
ac_add_options --enable-lto=full
ac_add_options --prefix=/usr/local
ac_add_options --without-wasm-sandboxed-libraries
ac_add_options --disable-bootstrap
ac_add_options --disable-dbus
ac_add_options --disable-necko-wifi
ac_add_options --enable-ffmpeg
ac_add_options --enable-alsa
ac_add_options --with-system-ffi
ac_add_options --with-system-gbm
ac_add_options --with-system-libdrm
ac_add_options --with-system-zlib
ac_add_options --with-system-nspr
ac_add_options --with-system-libevent
ac_add_options --with-system-pixman
ac_add_options --with-system-webp
ac_add_options --with-system-jpeg
ac_add_options --with-system-libvpx
EOF
cd ..
make build
make package

staging=$(mktemp -d)
mkdir -p "$staging/usr/local"
tar -xJf librewolf-*/obj-x86_64-pc-linux-gnu/dist/*.tar.xz -C "$staging/usr/local"
package_tcz "$staging" librewolf
