#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/swift-exif-test.XXXXXX")
trap 'python3 -c "import shutil,sys; shutil.rmtree(sys.argv[1], ignore_errors=True)" "$tmp"' EXIT HUP INT TERM
app="$root/Sources/SwiftExifTool/Resources"
clang -w -DSWIFTEXIFTOOL_HOST_TEST $(perl -MExtUtils::Embed -e ccopts) \
    -I "$root/Sources/CExifPerl/include" "$root/Sources/CExifPerl/bridge.c" \
    "$root/Tests/HostBridge/main.c" $(perl -MExtUtils::Embed -e ldopts) -o "$tmp/test"
before=$(shasum -a 256 "$root/Tests/HostBridge/ExifTool.jpg" "$root/Tests/SwiftExifToolTests/Fixtures/FujiFilm.raf")
"$tmp/test" "$app" "$app/ExifTool" "$root/Tests/HostBridge/ExifTool.jpg" \
    "$root/Tests/SwiftExifToolTests/Fixtures/FujiFilm.raf" "$tmp/output.jpg" "$tmp/output.raf" "$root/Tests/HostBridge/MP3.mp3" "$root/Tests/HostBridge/PNG.png" "$root/Tests/HostBridge/PDF.pdf"
after=$(shasum -a 256 "$root/Tests/HostBridge/ExifTool.jpg" "$root/Tests/SwiftExifToolTests/Fixtures/FujiFilm.raf")
[ "$before" = "$after" ] || { echo 'FAIL: source changed' >&2; exit 1; }
