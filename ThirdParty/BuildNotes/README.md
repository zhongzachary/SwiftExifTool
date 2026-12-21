# Perl runtime build

`Scripts/build-perl-runtime.sh` is the reproducible build recipe for
`PerlRuntime.xcframework`. It starts from the bundled
`ThirdParty/Sources/perl-5.40.2.tar.gz` and
`ThirdParty/Sources/perl-cross-1.6.2.tar.gz` archives and builds three arm64
slices:

- `ios-arm64` (iPhone/iPad device, iOS 16.0 or later)
- `ios-arm64-simulator` (Apple silicon iOS Simulator, iOS 16.0 or later)
- `macos-arm64` (Apple silicon Mac, macOS 13.0 or later)

The configuration snapshots in this directory are retained as historical
references from the initial experimental build; the script is the canonical
recipe.

## Requirements

- macOS with Xcode and the iPhoneOS, iPhoneSimulator, and macOS SDKs installed.
  Set `DEVELOPER_DIR` if `xcode-select` does not point at the desired Xcode.
- Xcode/Command Line Tools `xcrun`, `clang`, `make`, `ar`, `ranlib`,
  `libtool`, and standard shell utilities.
- No network access is required during the build.

The checked-in runtime was rebuilt with Xcode 27.3 (build 27C47), iOS SDK 27.3,
and macOS SDK 27.3, using Perl 5.40.2 and perl-cross 1.6.2.

## Usage

```sh
Scripts/build-perl-runtime.sh
Scripts/build-perl-runtime.sh --install
Scripts/build-perl-runtime.sh --output /tmp/PerlRuntime.xcframework
```

By default the generated XCFramework is written to
`.build/perl-runtime/PerlRuntime.xcframework`. Use `--install` to replace the
checked-in `PerlRuntime.xcframework`. Other options:

- `--jobs N` — parallel make jobs (defaults to the host CPU count).
- `--keep-work` — keep the temporary build directory for inspecting logs and
  generated sources.
- `--help` — show usage.

`SOURCE_DATE_EPOCH` can be set to override the timestamp used for the
`__DATE__`/`__TIME__` compiler macros. The default is `1743292800`
(2025-03-30 00:00:00 UTC). After rebuilding, run `swift test` to verify the
macOS slice and `Scripts/test-ios-simulator.sh` to verify the simulator slice.
Run
`xcodebuild -project Examples/MetadataEditor/MetadataEditor.xcodeproj -scheme MetadataEditor -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`
for a device link check.

## What the script does

For each slice, in an isolated temporary directory:

1. Extracts fresh copies of Perl 5.40.2 and perl-cross 1.6.2. Copies the
   perl-cross overlay into the Perl source tree, including the POSIX `sed`
   fixes in `configure_mods.sh` and `configure_version.sh` and the `readelf`
   shim used for Mach-O common-symbol size detection.
2. Creates a local `cc-ios` compiler wrapper using the arm64 SDK
   (`iphoneos`, `iphonesimulator`, or `macosx`), minimum iOS 16.0 or macOS
   13.0, and fixed `__DATE__`/`__TIME__` values from `SOURCE_DATE_EPOCH`.
3. Runs the perl-cross `buildmini` configuration with host `clang`, then the
   target `arm64-apple-darwin` configuration with:
   - `--no-dynaloader --all-static`
   - explicit cross type sizes and `-Dbyteorder=12345678`
   - `-Doptimize="-O2 -fno-strict-aliasing"`
   - `-Dd_nanosleep=undef`
   - `-Dd_dup3=undef` for the macOS slice (older macOS SDKs do not export
     `dup3`; Perl falls back to `dup2`)
   - `-Dccdlflags=`
   The `osname=darwin` value and `d_nanosleep=undef` host-config value are
   appended because perl-cross target/Darwin detection does not supply them.
4. Generates `config.h`, `xconfig.h`, and `Makefile.config`, builds the host
   `miniperl`, the target `libperl.a` (46 core objects), and the four
   statically registered XS modules: `Fcntl`, `Digest::MD5`, `Encode`
   (including `encengine` and `def_t`), and `Storable` (six XS objects).
5. Combines the 46 core objects and six XS objects into a deterministic
   `libPerlRuntime.a` with `libtool -static -D` (zero archive timestamps).
6. Copies the generated and source Perl headers and `.inc` files into
   `Headers/`, removes the transient configure `try.h`, writes
   `module.modulemap`, and assembles `Info.plist` and the three slices into
   `PerlRuntime.xcframework`.

## Reproducibility

The script sets `LC_ALL=C`/`LANG=C`, fixes compiler date/time macros via
`SOURCE_DATE_EPOCH`, invokes the target compiler by the stable shim name
`cc-ios` so generated headers do not contain a build-machine path, and links
the archives with `libtool -static -D`. Two consecutive builds using the same
Xcode/SDK/toolchain produced byte-identical XCFramework contents.

For the checked-in XCFramework built with Xcode 27.3 (27C47) / iOS SDK 27.3 /
macOS SDK 27.3:

- `ios-arm64/libPerlRuntime.a` SHA-256:
  `65efa2606bcfb310b241a12dc8240b3a3f7377c68fff65327788f5fc44e4afd4`
- `ios-arm64-simulator/libPerlRuntime.a` SHA-256:
  `83f5b04b42a51d6382d0784becd7529455fb6900930e3d659198147c8769f1c7`
- `macos-arm64/libPerlRuntime.a` SHA-256:
  `c8eae306f7ba4177c5cf2569a229bb895f81f119b3b79518abccbc1e8f73ff4c`

A different Xcode/SDK/toolchain version should still rebuild a working
runtime but can produce different object bytes and archive hashes.

## Historical snapshots

The `device/` and `simulator/` files are the original perl-cross configuration
snapshots, including a sanitized `/build/...` toolshim path. `cc-ios` in this
directory is the historical device-only wrapper; the build script generates
its own device and simulator wrappers. `configure_mods.sh` and
`configure_version.sh` remain the patched copies used by the script; the
original `configure_*.sh` patches replace GNU `sed` `\s` with POSIX
`[[:space:]]`. The original core objects were compiled without
`-fno-strict-aliasing`; the script includes that flag for both core and XS
objects to avoid the arm64 strict-aliasing miscompilation in
`Perl_sv_kill_backrefs` described in the repository history.

The `readelf` Mach-O compatibility shim in this directory is a clean-room,
MIT-licensed implementation written for this package. It converts Mach-O
common-symbol output from `nm` into the size-probe line format expected by
perl-cross and is used only during the runtime build; it is not copied into
the app runtime bundle.
