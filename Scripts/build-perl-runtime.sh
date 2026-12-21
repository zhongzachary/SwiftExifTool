#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Reproducibly rebuild PerlRuntime.xcframework from the bundled Perl 5.40.2
# and perl-cross 1.6.2 source archives. The build produces arm64 iOS device,
# arm64 iOS simulator (iOS 16.0+), and arm64 macOS (macOS 13.0+) slices.
set -eu

root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
original_path=$PATH
output="$root/.build/perl-runtime/PerlRuntime.xcframework"
output_set=0
install=0
keep_work=0
jobs=$(sysctl -n hw.ncpu 2>/dev/null || echo 4)

usage() {
    cat <<'EOF'
Usage: Scripts/build-perl-runtime.sh [options]

Rebuilds PerlRuntime.xcframework from ThirdParty/Sources and writes it to
.build/perl-runtime/PerlRuntime.xcframework by default.

Options:
  --output PATH     Write the generated XCFramework to PATH.
  --install         Replace the checked-in PerlRuntime.xcframework.
  --jobs N          Number of parallel make jobs (default: host CPU count).
  --keep-work       Keep the temporary build directory for inspection.
  -h, --help        Show this help.

Environment:
  DEVELOPER_DIR     Xcode developer directory to use for xcrun/clang.
                    Set this if xcode-select does not point at the desired Xcode.
  SOURCE_DATE_EPOCH Unix time used for __DATE__/__TIME__ in compiled objects.
                    Defaults to 1743292800 (2025-03-30 00:00:00 UTC) for
                    bit-for-bit reproducible output.
EOF
}

die() {
    echo "error: $*" >&2
    exit 1
}

while [ $# -gt 0 ]; do
    case "$1" in
        --output)
            [ $# -ge 2 ] || die "--output requires a path"
            output=$2
            output_set=1
            shift 2
            ;;
        --install)
            install=1
            shift
            ;;
        --jobs)
            [ $# -ge 2 ] || die "--jobs requires a number"
            jobs=$2
            shift 2
            ;;
        --keep-work)
            keep_work=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1"
            ;;
    esac
done

[ "$install" -eq 0 ] || [ "$output_set" -eq 0 ] || die "use either --output or --install, not both"
case "$jobs" in
    ''|*[!0-9]*) die "--jobs must be a positive integer" ;;
esac
[ "$jobs" -ge 1 ] || die "--jobs must be a positive integer"
[ -f "$root/ThirdParty/Sources/perl-5.40.2.tar.gz" ] || die "missing bundled Perl source archive"
[ -f "$root/ThirdParty/Sources/perl-cross-1.6.2.tar.gz" ] || die "missing bundled perl-cross source archive"

for tool in xcrun clang make ar ranlib tar cp; do
    command -v "$tool" >/dev/null 2>&1 || die "required tool not found: $tool"
done
xcrun --sdk iphoneos --show-sdk-path >/dev/null 2>&1 || die "iPhoneOS SDK not found (check DEVELOPER_DIR/xcode-select)"
xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1 || die "iPhoneSimulator SDK not found (check DEVELOPER_DIR/xcode-select)"
xcrun --sdk macosx --show-sdk-path >/dev/null 2>&1 || die "macOS SDK not found (check DEVELOPER_DIR/xcode-select)"

libtool_bin=$(xcrun --find libtool 2>/dev/null || true)
[ -n "$libtool_bin" ] || libtool_bin=/usr/bin/libtool
[ -x "$libtool_bin" ] || die "libtool not found"

raw_arch=$(uname -m)
case "$raw_arch" in
    arm64|aarch64) host_arch=aarch64-apple-darwin ;;
    x86_64) host_arch=x86_64-apple-darwin ;;
    *) die "unsupported build host architecture: $raw_arch" ;;
esac

work=$(mktemp -d "${TMPDIR:-/tmp}/swift-exif-runtime.XXXXXX")
cleanup() {
    if [ "$keep_work" -eq 1 ]; then
        echo "Kept temporary work directory: $work"
    else
        rm -rf "$work"
    fi
}
trap cleanup EXIT HUP INT TERM

SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-1743292800}
case "$SOURCE_DATE_EPOCH" in
    ''|*[!0-9]*) die "SOURCE_DATE_EPOCH must be a non-negative integer" ;;
esac
build_date=$(date -u -r "$SOURCE_DATE_EPOCH" '+%b %e %Y' 2>/dev/null || date -u -d "@$SOURCE_DATE_EPOCH" '+%b %e %Y')
build_time=$(date -u -r "$SOURCE_DATE_EPOCH" '+%H:%M:%S' 2>/dev/null || date -u -d "@$SOURCE_DATE_EPOCH" '+%H:%M:%S')
[ -n "$build_date" ] && [ -n "$build_time" ] || die "could not format SOURCE_DATE_EPOCH"

export LC_ALL=C
export LANG=C
export MAKE=make

run_logged() {
    label=$1
    log=$2
    shift 2
    printf '==> %s\n' "$label"
    if ! "$@" >"$log" 2>&1; then
        echo "error: $label failed; last log lines:" >&2
        tail -80 "$log" >&2
        exit 1
    fi
}

# build_slice <slice> <sdk> <minimum-version-flag>
build_slice() {
    slice=$1
    sdk=$2
    min_flag=$3
    slice_work="$work/slice-$slice"
    src="$slice_work/src/perl-5.40.2"
    toolshim="$slice_work/toolshim"
    result="$slice_work/result"
    mkdir -p "$slice_work/src" "$slice_work/perl-cross" "$toolshim" "$result"

    tar -xzf "$root/ThirdParty/Sources/perl-5.40.2.tar.gz" -C "$slice_work/src"
    chmod -R u+w "$slice_work/src"
    tar -xzf "$root/ThirdParty/Sources/perl-cross-1.6.2.tar.gz" -C "$slice_work/perl-cross" --strip-components=1
    chmod -R u+w "$slice_work/perl-cross"
    cp -R "$slice_work/perl-cross/." "$src/"
    cp "$root/ThirdParty/BuildNotes/configure_mods.sh" "$src/cnf/configure_mods.sh"
    cp "$root/ThirdParty/BuildNotes/configure_version.sh" "$src/cnf/configure_version.sh"
    cp "$root/ThirdParty/BuildNotes/readelf" "$toolshim/readelf"

    printf '%s\n' '#!/bin/sh' "SDK=\"$sdk\"" \
        "exec xcrun --sdk \"\$SDK\" clang -arch arm64 -isysroot \"\$(xcrun --sdk \"\$SDK\" --show-sdk-path)\" \"$min_flag\" -Wno-builtin-macro-redefined '-D__DATE__=\"$build_date\"' '-D__TIME__=\"$build_time\"' \"\$@\"" \
        >"$toolshim/cc-ios"
    chmod +x "$toolshim/cc-ios" "$toolshim/readelf"
    PATH="$toolshim:$original_path"
    export PATH

    cd "$src"
    echo "    [$slice] configuring host miniperl"
    run_logged "[$slice] configure host miniperl" "$slice_work/configure-buildmini.log" \
        env AR=ar NM=nm RANLIB=ranlib OBJDUMP=objdump READELF=readelf \
        ./configure --mode=buildmini --cc=clang --set-byteorder=12345678 \
        --build= --buildarch="$host_arch"
    # buildmini does not define these on all Darwin hosts; needed for config_h.SH.
    printf "\nd_nanosleep='undef'\nosname='darwin'\n" >>xconfig.sh

    echo "    [$slice] configuring target Perl for arm64-apple-darwin"
    if [ "$slice" = macos ]; then
        dup3_flag="-Dd_dup3=undef"
    else
        dup3_flag="-Dd_dup3=define"
    fi
    run_logged "[$slice] configure target" "$slice_work/configure-target.log" \
        env AR=ar NM=nm RANLIB=ranlib OBJDUMP=objdump READELF=readelf \
        ./configure --mode=target --target=arm64-apple-darwin \
        --with-cc=cc-ios --with-ranlib=ranlib --no-dynaloader --all-static \
        -Dccdlflags= -Doptimize="-O2 -fno-strict-aliasing" \
        -Dcharsize=1 -Dshortsize=2 -Dintsize=4 -Dlongsize=8 -Ddoublesize=8 \
        -Dptrsize=8 -Dlongdblsize=8 -Dlonglongsize=8 -Dbyteorder=12345678 \
        -Dd_nanosleep=undef "$dup3_flag"
    # perl-cross target configuration does not identify Darwin as osname.
    if ! grep -q "^osname='darwin'" config.sh; then
        printf "\nosname='darwin'\n" >>config.sh
    fi

    echo "    [$slice] generating headers and Makefile.config"
    run_logged "[$slice] generate config.h" "$slice_work/generate-config.log" \
        env CONFIG_SH=config.sh CONFIG_H=config.h ./config_h.SH
    run_logged "[$slice] generate xconfig.h" "$slice_work/generate-xconfig.log" \
        env CONFIG_SH=xconfig.sh CONFIG_H=xconfig.h ./config_h.SH
    run_logged "[$slice] generate Makefile.config" "$slice_work/generate-makefile-config.log" \
        ./Makefile.config.SH

    echo "    [$slice] building miniperl and static core library"
    run_logged "[$slice] make miniperl" "$slice_work/make-miniperl.log" make -j"$jobs" miniperl
    run_logged "[$slice] make libperl" "$slice_work/make-libperl.log" make -j"$jobs" libperl

    echo "    [$slice] building selected XS extensions"
    run_logged "[$slice] make XS extensions" "$slice_work/make-xs.log" make -j"$jobs" \
        ext/Fcntl/pm_to_blib cpan/Digest-MD5/pm_to_blib \
        cpan/Encode/pm_to_blib dist/Storable/pm_to_blib

    objects="$slice_work/objects"
    mkdir -p "$objects"
    ar -t libperl.a | grep '\.o$' | while IFS= read -r obj; do
        cp "$src/$obj" "$objects/$obj"
    done
    cp "$src/ext/Fcntl/Fcntl.o" "$objects/Fcntl.o"
    cp "$src/cpan/Digest-MD5/MD5.o" "$objects/MD5.o"
    cp "$src/cpan/Encode/Encode.o" "$objects/Encode.o"
    cp "$src/cpan/Encode/encengine.o" "$objects/encengine.o"
    cp "$src/cpan/Encode/def_t.o" "$objects/def_t.o"
    cp "$src/dist/Storable/Storable.o" "$objects/Storable.o"
    object_count=$(find "$objects" -type f -name '*.o' | wc -l | tr -d ' ')
    [ "$object_count" -eq 52 ] || die "[$slice] expected 52 runtime objects, found $object_count"

    mkdir -p "$result/Headers"
    cp "$src"/*.h "$result/Headers/"
    cp "$src"/*.inc "$result/Headers/"
    rm -f "$result/Headers/try.h"
    cat >"$result/Headers/module.modulemap" <<'EOF'
module PerlRuntime [system] {
  header "EXTERN.h"
  header "perl.h"
  export *
}
EOF

    (cd "$objects" && "$libtool_bin" -static -D -o "$result/libPerlRuntime.a" *.o) \
        >"$slice_work/libtool.log" 2>&1 || {
            echo "error: [$slice] libtool failed" >&2
            tail -80 "$slice_work/libtool.log" >&2
            exit 1
        }
}

( build_slice device iphoneos -miphoneos-version-min=16.0 )
( build_slice simulator iphonesimulator -mios-simulator-version-min=16.0 )
( build_slice macos macosx -mmacosx-version-min=13.0 )

xcf="$work/PerlRuntime.xcframework"
mkdir -p "$xcf/ios-arm64" "$xcf/ios-arm64-simulator" "$xcf/macos-arm64"
cp "$work/slice-device/result/libPerlRuntime.a" "$xcf/ios-arm64/libPerlRuntime.a"
cp -R "$work/slice-device/result/Headers" "$xcf/ios-arm64/Headers"
cp "$work/slice-simulator/result/libPerlRuntime.a" "$xcf/ios-arm64-simulator/libPerlRuntime.a"
cp -R "$work/slice-simulator/result/Headers" "$xcf/ios-arm64-simulator/Headers"
cp "$work/slice-macos/result/libPerlRuntime.a" "$xcf/macos-arm64/libPerlRuntime.a"
cp -R "$work/slice-macos/result/Headers" "$xcf/macos-arm64/Headers"
cat >"$xcf/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>AvailableLibraries</key>
	<array>
		<dict>
			<key>BinaryPath</key>
			<string>libPerlRuntime.a</string>
			<key>HeadersPath</key>
			<string>Headers</string>
			<key>LibraryIdentifier</key>
			<string>ios-arm64-simulator</string>
			<key>LibraryPath</key>
			<string>libPerlRuntime.a</string>
			<key>SupportedArchitectures</key>
			<array>
				<string>arm64</string>
			</array>
			<key>SupportedPlatform</key>
			<string>ios</string>
			<key>SupportedPlatformVariant</key>
			<string>simulator</string>
		</dict>
		<dict>
			<key>BinaryPath</key>
			<string>libPerlRuntime.a</string>
			<key>HeadersPath</key>
			<string>Headers</string>
			<key>LibraryIdentifier</key>
			<string>ios-arm64</string>
			<key>LibraryPath</key>
			<string>libPerlRuntime.a</string>
			<key>SupportedArchitectures</key>
			<array>
				<string>arm64</string>
			</array>
			<key>SupportedPlatform</key>
			<string>ios</string>
		</dict>
		<dict>
			<key>BinaryPath</key>
			<string>libPerlRuntime.a</string>
			<key>HeadersPath</key>
			<string>Headers</string>
			<key>LibraryIdentifier</key>
			<string>macos-arm64</string>
			<key>LibraryPath</key>
			<string>libPerlRuntime.a</string>
			<key>SupportedArchitectures</key>
			<array>
				<string>arm64</string>
			</array>
			<key>SupportedPlatform</key>
			<string>macos</string>
		</dict>
	</array>
	<key>CFBundlePackageType</key>
	<string>XFWK</string>
	<key>XCFrameworkFormatVersion</key>
	<string>1.0</string>
</dict>
</plist>
EOF

if [ "$install" -eq 1 ]; then
    destination="$root/PerlRuntime.xcframework"
    staging="$root/.PerlRuntime.xcframework.new.$$"
    rm -rf "$staging"
    cp -R "$xcf" "$staging"
    rm -rf "$destination"
    mv "$staging" "$destination"
else
    destination=$output
    mkdir -p "$(dirname "$destination")"
    rm -rf "$destination"
    cp -R "$xcf" "$destination"
fi
echo "Built $destination"
