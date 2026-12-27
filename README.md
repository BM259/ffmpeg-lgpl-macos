# ffmpeg-lgpl-macos

LGPL builds of `ffmpeg` and `ffprobe` 9.1 for macOS on Apple silicon (arm64), macOS 12 or later.

No GPL, version3 or nonfree parts. H.264 encoding uses Apple VideoToolbox. `drawtext` uses FreeType 2.15.0
and HarfBuzz 15.2.0, linked statically. No network protocols.

## Files

Each release holds:

- the zip with `ffmpeg`, `ffprobe` and the licence texts;
- the exact source archives they were built from, with the upstream signatures for FFmpeg and FreeType;
- `SHA256SUMS`.

## Build

On Apple silicon, with the Xcode command line tools and `pkg-config`, put the three source archives in one folder:

    ./build.sh <source folder> <empty output folder>

The binaries are signed ad hoc, not notarized.

## Licences

- FFmpeg: LGPL 2.1 or later (`licenses/COPYING.LGPLv2.1`, `licenses/LICENSE.md`).
- FreeType: FreeType Licence (`licenses/FreeType-FTL.TXT`). Portions of this software are copyright © 2026
  The FreeType Project (www.freetype.org). All rights reserved.
- HarfBuzz: "Old MIT" (`licenses/HarfBuzz-COPYING`).
