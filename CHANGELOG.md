# Changelog

All notable changes to SwiftExifTool are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.1] - 2026-12-21

Replaces the briefly published 0.2.0 build, which could fail to link against
macOS SDK versions that do not export `dup3`.

### Added

- Native arm64 macOS 13+ runtime slice (`macos-arm64`) in
  `PerlRuntime.xcframework`, built from the bundled Perl 5.40.2 and
  perl-cross 1.6.2 archives.
- macOS 13 platform declaration and macOS `PerlRuntime` linkage in
  `Package.swift`.
- macOS `swift test` now exercises the embedded runtime read/write and
  overwrite tests instead of skipping the runtime test.
- `Scripts/build-perl-runtime.sh` builds iOS device, iOS Simulator, and macOS
  arm64 slices.
- Expanded the Swift test suite with ExifTool 13.59 fixtures covering
  read/write metadata for JPEG, HEIC, DNG, CR2, CR3, NEF, RAF, RW2, and X3F
  files from Sony, Canon, Nikon, Fujifilm, Panasonic, Olympus, Sigma, Pentax,
  Apple, and Google cameras.

### Fixed

- The runtime slices disable `dup3` and use the `dup2` fallback so they build
  and link with Xcode SDK versions that do not declare/export `dup3`.

## [0.1.0] - 2026-12-20

Initial public release.

### Added

- Swift API for reading metadata from local files and writing edited copies with
  `SwiftExifTool.readMetadata(at:)` and
  `SwiftExifTool.writeMetadata(_:from:to:allowOverwrite:)`.
- Public types `MetadataDocument`, `MetadataTag`, `MetadataEdit`, and
  `SwiftExifToolError`.
- Optional `allowOverwrite` behavior, defaulting to `false`. Existing
  destinations are rejected by default; when enabled, replacement output is
  staged and renamed into place.
- Support for adding writable tags not present in the source file, including
  GPS coordinates with explicit hemisphere reference tags.
- SwiftUI example app (`Examples/MetadataEditor`) demonstrating file import,
  tag editing, copy creation, and sharing.
- App privacy manifest (`PrivacyInfo.xcprivacy`) declaring no tracking or data
  collection and file-timestamp API usage.
- Bundled license and third-party notice resources under `Licenses/` in the
  SwiftExifTool resource bundle.
- Reproducible `PerlRuntime.xcframework` build recipe in
  `Scripts/build-perl-runtime.sh`, including deterministic compilation flags,
  fixed `SOURCE_DATE_EPOCH`, and deterministic static archive linking from the
  bundled Perl 5.40.2 and perl-cross 1.6.2 source archives.
- Host bridge test script, automatic iOS Simulator test script, license-resource
  synchronization check, and GitHub Actions CI workflow.

### Fixed

- Rebuilt the embedded arm64 iOS Perl runtime with `-O2 -fno-strict-aliasing`
  to avoid a strict-aliasing miscompilation in `Perl_sv_kill_backrefs` that
  raised `panic: magic_killbackrefs` on stash deletion (for example,
  `use warnings`).
- Corrected the Swift Package resource layout so the embedded ExifTool, Perl,
  app, license, and privacy resources are found from `Bundle.module`.
- Restricted the example project simulator builds to arm64, matching the
  arm64-only simulator runtime slice.
- Clarified licensing as MIT for original SwiftExifTool code and the Perl
  Artistic License option for bundled ExifTool/Perl components, with the GPL
  alternative documented in `GPL-ALTERNATIVE.md`.

### Runtime

- Embedded ExifTool 13.59 and Perl 5.40.2.
- Supports iOS/iPadOS 16 or later on arm64 devices and Apple silicon arm64
  simulators. There is no x86_64 simulator, Mac Catalyst, or macOS runtime
  slice.
- Statically registered Perl XS extensions: `Fcntl`, `Encode`, `Storable`, and
  `Digest::MD5`.

### Verified

- Host bridge tests pass for JPEG, RAF, MP3, PNG, and PDF fixtures.
- macOS `swift test` passes (embedded runtime test skipped outside iOS).
- arm64 iOS Simulator package tests pass for RAF reading, copy writing,
  overwrite refusal, and explicit overwrite.
- App-hosted smoke test passed on a physical iPhone 15 Pro running iOS 27.3:
  RAF read, Unicode copy-write, read-back, and overwrite refusal.
- Example app builds for arm64 Simulator and signed iOS device and launches on
  the iPhone.
- Consecutive clean runtime builds on the same Xcode/SDK/toolchain produce
  byte-identical `PerlRuntime.xcframework` contents.
