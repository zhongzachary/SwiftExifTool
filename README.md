# SwiftExifTool

SwiftExifTool is a **Swift wrapper around ExifTool** for iOS, iPadOS, and macOS. It embeds ExifTool 13.59 and Perl 5.40.2 in-process; it is not a Swift rewrite of ExifTool. The repository also contains a small SwiftUI app showing one iOS/iPadOS integration.

> **Experimental:** the package compiles and links for iOS/iPadOS and macOS arm64. The embedded runtime has passed read/write tests on an arm64 iOS 27.3 Simulator, on a physical iPhone 15 Pro running iOS 27.3, and on arm64 macOS with Xcode 27.3. Use copies of files for testing and verify output in your own tools before relying on it.

## Requirements

- iOS/iPadOS 16 or later, or macOS 13 or later, arm64.
- Swift Package Manager with Swift tools 5.9 or later.
- The simulator and macOS runtime slices are arm64 only (Apple silicon). There is no x86_64 simulator, Intel macOS, or Mac Catalyst slice.
- Built and tested with Xcode 27.3. The runtime contains Perl core and selected standard modules plus statically registered `Fcntl`, `Encode`, `Storable`, and `Digest::MD5`; ExifTool features that require other optional modules or XS extensions may not work in every configuration.

## Installation

### Xcode

1. Open **File → Add Package Dependencies**.
2. Enter `https://github.com/zhongzachary/SwiftExifTool.git`.
3. Add the `SwiftExifTool` library product to your app target.

### Package.swift

Add the package and product to your manifest:

```swift
dependencies: [
    .package(url: "https://github.com/zhongzachary/SwiftExifTool.git", from: "0.2.1")
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "SwiftExifTool", package: "SwiftExifTool")
        ]
    )
]
```

## Usage

```swift
import SwiftExifTool

let metadata = try SwiftExifTool.readMetadata(at: sourceURL)
let editableTags = metadata.tags.filter(\.isEditable)

try SwiftExifTool.writeMetadata(
    [MetadataEdit(tag: "IFD0:Artist", value: "Photographer")],
    from: sourceURL,
    to: newFileURL
)
```

`writeMetadata` leaves the source file unchanged. By default the destination must not already exist; pass `allowOverwrite: true` to replace an existing destination:

```swift
try SwiftExifTool.writeMetadata(
    [MetadataEdit(tag: "IFD0:Artist", value: "Photographer")],
    from: sourceURL,
    to: existingURL,
    allowOverwrite: true
)
```

When replacing an existing destination, the output is staged in a temporary sibling directory and then renamed into place. A failed write or warning preserves the existing destination. The default non-overwrite path may leave an output file after a failure or warning; treat it as unverified and remove it if needed.

### Tag names and adding tags

Use ExifTool `Group:Tag` names for unambiguous edits. `readMetadata(at:)` lists only tags already present in the file, but `writeMetadata` can add a tag when ExifTool supports writing it for that file type. For example, to add GPS coordinates:

```swift
try SwiftExifTool.writeMetadata([
    MetadataEdit(tag: "GPS:GPSLatitude", value: "37.3349"),
    MetadataEdit(tag: "GPS:GPSLatitudeRef", value: "N"),
    MetadataEdit(tag: "GPS:GPSLongitude", value: "122.0090"),
    MetadataEdit(tag: "GPS:GPSLongitudeRef", value: "W")
], from: sourceURL, to: newFileURL)
```

Use explicit hemisphere ref tags (`N`/`S`, `E`/`W`) for signed coordinates. ExifTool determines which file formats and tags it can read or write. The package exposes scalar writable tags; binary, structured, list-valued, duplicate qualified tags, and filesystem pseudo-tags are read-only in this version. A tag marked editable may still be rejected by ExifTool for a particular file or value. Write support and metadata preservation vary by file format and camera model.

### Error handling

All operations are synchronous and throw `SwiftExifToolError`:

```swift
do {
    let document = try SwiftExifTool.readMetadata(at: sourceURL)
    // Use document.tags, document.canWrite, and document.warning.
} catch let error as SwiftExifToolError {
    switch error {
    case .invalidFileURL:
        // The URL is not a local file URL.
    case .invalidEdit(let detail):
        // Empty/duplicate edits, NUL bytes, or a value over 8192 UTF-8 bytes.
    case .missingResources:
        // The package resource bundle could not be found.
    case .operationFailed(let message):
        // ExifTool or the embedded interpreter reported an error.
    case .invalidResponse:
        // The bridge returned malformed data.
    }
} catch {
    // Defensive fallback.
}
```

`readMetadata` returns ExifTool warnings in `MetadataDocument.warning` instead of throwing. `writeMetadata` throws on ExifTool errors and warnings, and throws if the destination already exists (unless `allowOverwrite` is `true`), is the source, or uses an unsupported format or tag.

### Threading and file access

- The interpreter and ExifTool run in-process. Calls are synchronous and serialized; perform file I/O away from the main thread.
- The app is responsible for security-scoped access and file coordination for provider URLs. The package operates on local file URLs and does not import Photos-library assets or coordinate access for you.
- The package ships a privacy manifest declaring no tracking/data collection and the file-timestamp required-reason APIs used when reading and writing files (`C617.1` for app-container files and `3B52.1` for user-selected files). Review your app's own privacy manifest alongside it before App Store submission.

## Example app

Open `Examples/MetadataEditor/MetadataEditor.xcodeproj` in Xcode and select the `MetadataEditor` scheme. To run on a physical device, select your development team under Signing & Capabilities and change the bundle identifier if necessary.

Choose a file from Files, search or select an editable tag, then tap **Create Copy** and **Share Copy** to save or share the new file. The app imports a working copy into temporary storage and uses a new, unique output filename; it does not overwrite the source or edit Photos-library assets in place.

## Development and testing

- `swift test` on macOS runs API input validation and the embedded runtime tests against the arm64 macOS slice. The fixture suite exercises ExifTool 13.59 files for JPEG, HEIC, DNG, CR2, CR3, NEF, RAF, RW2, and X3F across Sony, Canon, Nikon, Fujifilm, Panasonic, Olympus, Sigma, Pentax, Apple, and Google cameras, verifying metadata viewing, copy editing, read-back, and source preservation; the RAF test also verifies overwrite refusal and explicit overwrite.
- `Scripts/test-host-bridge.sh` compiles the same C/Perl bridge against the macOS system Perl and exercises JPEG, RAF, MP3, PNG, and PDF fixture reads, JPEG and RAF copy writes, Unicode, refusal to overwrite by default, and explicit overwrite. It does **not** test the embedded Perl binaries.
- The package's iOS Simulator test exercises the embedded Perl runtime on arm64, including RAF read, copy-write, read-back, refusal to overwrite by default, and explicit overwrite. `Scripts/test-ios-simulator.sh` selects an available iPhone Simulator automatically, or accepts an `xcodebuild` destination string as its first argument:

  ```sh
  Scripts/test-ios-simulator.sh
  # or:
  Scripts/test-ios-simulator.sh 'platform=iOS Simulator,id=<UDID>'
  ```

- `Scripts/build-perl-runtime.sh` rebuilds `PerlRuntime.xcframework` from the bundled Perl 5.40.2 and perl-cross 1.6.2 archives for iOS device, iOS Simulator, and macOS arm64 with deterministic flags and archive timestamps; use `--install` to replace the checked-in runtime. On the same Xcode/SDK/toolchain, consecutive builds produce byte-identical output. See `ThirdParty/BuildNotes/README.md` for details.
- GitHub Actions runs the host bridge tests, macOS package tests, license-resource check, example-app simulator build, iOS Simulator package tests, and a from-source runtime rebuild plus simulator test on pushes and pull requests.

- The embedded runtime also passed an app-hosted smoke test on a physical iPhone 15 Pro (iOS 27.3): RAF read, Unicode copy-write, read-back, and overwrite refusal. The example app builds for the arm64 Simulator, builds signed for device, and launches on the iPhone. Its host app has not been exercised through a full manual file-picker workflow on a physical device. Test full-sized files from the camera models and editors you use before relying on the iOS build.

## Runtime and third-party notices

The core Perl objects are built with `-O2 -fno-strict-aliasing` to avoid a strict-aliasing miscompilation in `Perl_sv_kill_backrefs`. `Scripts/build-perl-runtime.sh` provides the reproducible `PerlRuntime.xcframework` build recipe from the bundled Perl 5.40.2 and perl-cross 1.6.2 source archives, including the patched perl-cross scripts and deterministic archive linking. See `ThirdParty/BuildNotes/README.md` for recipe details, historical configuration snapshots, and known limitations. The Perl source archive, perl-cross source archive, and license texts are included under `ThirdParty` and the package root.

ExifTool is copyright Phil Harvey and distributed under the same terms as Perl (the Perl Artistic License or GPL). Perl is copyright Larry Wall and contributors; bundled modules retain their copyright notices. This package distributes and documents the embedded ExifTool and Perl components under the **Perl Artistic License** option, not the GPL option. See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for the component inventory, app distribution checklist, and license locations, and [`GPL-ALTERNATIVE.md`](GPL-ALTERNATIVE.md) for the upstream GPL alternative. The notices are an implementation guide, not legal advice.

## License

Original SwiftExifTool code (the Swift wrapper, C bridge, `Writer.pm`, scripts, tests, and example app) is licensed under the [MIT License](LICENSE). Bundled ExifTool 13.59, Perl 5.40.2, modules, data, test fixtures, and build materials retain their own licenses and notices.

The package is structured so commercial and proprietary apps can use it without sharing their own source code:

- **SwiftExifTool original code:** MIT — keep the copyright and permission notice.
- **Embedded ExifTool/Perl runtime and modules:** Perl Artistic License option — keep the notices/license texts, attribute the components, and follow the Artistic source/standard-version conditions for embedded object code. The GPL alternative is preserved for reference in `PERL-GPL-LICENSE` and documented in [`GPL-ALTERNATIVE.md`](GPL-ALTERNATIVE.md), but is not selected for normal app distribution.
- **MD5/Unicode and individual Perl modules:** preserve their notices and license terms.

Copies of the license and third-party notice files are included in the SwiftExifTool resource bundle under `Licenses/` so an app can surface them in an acknowledgements or licenses screen. See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for the full inventory and checklist and [`CHANGELOG.md`](CHANGELOG.md) for release history. See [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`SECURITY.md`](SECURITY.md) for contribution and vulnerability reporting guidance.
