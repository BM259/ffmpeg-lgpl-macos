#!/bin/bash
# LGPL ffmpeg and ffprobe for macOS arm64, from signed or checksummed sources.
# No GPL, no version3, no nonfree. VideoToolbox, AudioToolbox, the SDK's zlib, and FreeType and
# HarfBuzz (for drawtext) built here and linked statically.
# Usage: build.sh <folder with the three source tarballs> <empty output folder>
# Needs pkg-config (PKG_CONFIG, default /opt/homebrew/bin/pkg-config); it only sees this build's .pc files.
set -euo pipefail
src="$(cd "$1" && pwd)"
out="$(mkdir -p "$2" && cd "$2" && pwd)"
pkgconfig="${PKG_CONFIG:-/opt/homebrew/bin/pkg-config}"
[ "$(uname -m)" = arm64 ] || { echo "Apple silicon only" >&2; exit 1; }
(cd "$src" && shasum -a 256 -c - <<'SUMS'
1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433  ffmpeg-9.1.tar.xz
93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5  freetype-2.15.0.tar.xz
e2ec49090744383cdbe7df808c1cedaafba06a97be8dc4211fe546ba585f12cb  harfbuzz-15.2.0.tar.xz
SUMS
)
# A neutral build folder: no personal path may end up in the binaries.
work="$(mktemp -d /private/tmp/ffmpeg-lgpl.XXXXXX)"
trap 'rm -rf "$work"' EXIT
for f in ffmpeg-9.1 freetype-2.15.0 harfbuzz-15.2.0; do tar -xf "$src/$f.tar.xz" -C "$work"; done
dep="$work/dep"
jobs="$(/usr/sbin/sysctl -n hw.ncpu)"
export PATH=/usr/bin:/bin:/usr/sbin:/sbin MACOSX_DEPLOYMENT_TARGET=12.0
unset CFLAGS CXXFLAGS LDFLAGS CPPFLAGS PKG_CONFIG_PATH LIBRARY_PATH CPATH
min=-mmacosx-version-min=12.0

cd "$work/freetype-2.15.0"
CC=/usr/bin/clang CFLAGS="-O2 $min" ac_cv_header_hvf_Scaler_h=no ./configure --prefix="$dep" --disable-shared --enable-static \
  --with-zlib=no --with-png=no --with-bzip2=no --with-brotli=no --with-harfbuzz=no
make -j"$jobs"
make install

cd "$work/harfbuzz-15.2.0"
/usr/bin/clang++ -std=c++17 -O2 $min -fno-exceptions -fno-rtti -DHAVE_PTHREAD=1 -DHAVE_FREETYPE=1 \
  -I"$dep/include/freetype2" -Isrc -c src/harfbuzz.cc -o harfbuzz.o
/usr/bin/ar rcs "$dep/lib/libharfbuzz.a" harfbuzz.o
mkdir -p "$dep/include/harfbuzz"
cp src/hb*.h "$dep/include/harfbuzz/"
cat > "$dep/lib/pkgconfig/harfbuzz.pc" <<PC
Name: harfbuzz
Description: HarfBuzz text shaping (static)
Version: 15.2.0
Requires: freetype2
Cflags: -I$dep/include/harfbuzz
Libs: -L$dep/lib -lharfbuzz -lc++
PC

cd "$work/ffmpeg-9.1"
PKG_CONFIG_LIBDIR="$dep/lib/pkgconfig" ./configure --prefix=/opt/ffmpeg-lgpl --arch=arm64 \
  --cc=/usr/bin/clang --pkg-config="$pkgconfig" --pkg-config-flags=--static \
  --disable-autodetect --enable-videotoolbox --enable-audiotoolbox --enable-zlib \
  --enable-libfreetype --enable-libharfbuzz \
  --enable-pthreads --disable-network --disable-doc --disable-debug --disable-ffplay \
  --extra-cflags="$min" --extra-ldflags="$min"
PKG_CONFIG_LIBDIR="$dep/lib/pkgconfig" make -j"$jobs" ffmpeg ffprobe
cp ffmpeg ffprobe COPYING.LGPLv2.1 LICENSE.md "$out/"
cp "$work/freetype-2.15.0/docs/FTL.TXT" "$out/FreeType-FTL.TXT"
cp "$work/harfbuzz-15.2.0/COPYING" "$out/HarfBuzz-COPYING"
/usr/bin/codesign -s - -f "$out/ffmpeg" "$out/ffprobe"
(cd "$out" && shasum -a 256 ffmpeg ffprobe | tee SHA256SUMS)
