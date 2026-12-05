#!/bin/bash
set -euo pipefail
ROOT=$PWD
cat source.part* | tar xz
cd upstream/nds
export CC=arm-linux-gnueabihf-gcc CXX=arm-linux-gnueabihf-g++ AR=arm-linux-gnueabihf-ar
export CROSS=arm-linux-gnueabihf- MOD=r36s
export PKG_CONFIG_LIBDIR=/usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig
FLAGS='-O2 -marm -march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -fPIC -DR36S -DREL_VER=0x74435f04 -I/usr/include/SDL2'
export CFLAGS="$FLAGS" CXXFLAGS="$FLAGS"
export MORE_CFLAGS="$FLAGS" MORE_LDFLAGS='-ljson-c -lstdc++'
make -C common MOD=r36s
make -C detour MOD=r36s
make -C alsa MOD=r36s
cd sdl2
bash autogen.sh
LDFLAGS='-Wl,-rpath-link,../common -Wl,-rpath-link,../detour' ./configure --host=arm-linux-gnueabihf --enable-video --disable-video-x11 --disable-video-wayland --disable-video-vulkan --disable-video-opengl --disable-video-opengles --disable-video-opengles2 --disable-hidapi-joystick --disable-static
make -j2
cd ..
# Runner must link to Debian SDL, never the NDS client hook.
$CC $FLAGS -DRUNNER -Icommon -Irunner runner/runner.c common/common.c -o runner/runner -lSDL2 -lSDL2_image -lSDL2_ttf -lEGL -lGLESv2 -ljson-c -lrt -lpthread -lm
D="$ROOT/out/ROOTFS/opt/deepds-next"
mkdir -p "$D/lib"
cp common/libcommon.so detour/libdtr.so alsa/libasound.so.2 "$D/lib/"
cp -L sdl2/build/.libs/libSDL2-2.0.so.0 "$D/lib/libSDL2-2.0.so.0"
cp runner/runner "$D/"
cp -r drastic/res "$D/"
cp -r assets/r36s/res/. "$D/res/"
cp -r drastic/config "$D/"
cp "$ROOT/launch.sh" "$D/"
cp LICENSE "$D/LICENSE"
cp "$ROOT/README.md" "$ROOT/out/"
for f in "$D/runner" "$D/lib/"*.so*; do arm-linux-gnueabihf-readelf -h "$f" | grep 'Machine:.*ARM'; done
(cd "$D"; sha256sum runner lib/* launch.sh > SHA256SUMS)
