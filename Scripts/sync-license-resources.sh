#!/bin/sh
# SPDX-License-Identifier: MIT
# Keep license files shipped in the SwiftExifTool resource bundle in sync with
# the repository-root copies.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
dest="$root/Sources/SwiftExifTool/Resources/Licenses"
mode=${1:-sync}
if [ "$mode" = "--check" ]; then
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/swift-exif-licenses.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    target="$tmp/Licenses"
else
    target="$dest"
    rm -rf "$target"
fi
mkdir -p "$target/ThirdParty"
for file in LICENSE EXIFTOOL-LICENSE GPL-ALTERNATIVE.md PERL-ARTISTIC-LICENSE PERL-GPL-LICENSE THIRD_PARTY_NOTICES.md; do
    cp "$root/$file" "$target/$file"
done
for file in Digest-MD5-NOTICE.txt UNICODE-DATA-LICENSE.txt PERL-CROSS-LICENSE.txt; do
    cp "$root/ThirdParty/$file" "$target/ThirdParty/$file"
done
if [ "$mode" = "--check" ]; then
    diff -ru "$dest" "$tmp/Licenses"
fi
