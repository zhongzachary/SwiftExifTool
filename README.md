# SwiftExifTool

SwiftExifTool is a **Swift wrapper around ExifTool** for iOS and iPadOS. It embeds ExifTool 13.59 and Perl 5.40.2; it is not a Swift rewrite of ExifTool. The repository also contains a small SwiftUI app for trying the package.

> **Experimental:** the package and example app compile and link for iOS, but this embedded Perl build has not been run on an iPhone, iPad, or simulator. The available simulators failed to boot in the build environment. Use copies of files for testing and verify the output in your own tools before relying on it.

## Requirements and integration

- iOS/iPadOS 16 or later, arm64. The simulator binary supports arm64 (Apple silicon); there is no x86_64 simulator or Mac Catalyst slice.
- In Xcode, use **File → Add Package Dependencies → Add Local**, select this repository, and add the `SwiftExifTool` library product to your app.
- The interpreter and ExifTool run in-process. Calls are synchronous and serialized; perform file I/O away from the main thread. The app is responsible for security-scoped access and file coordination for provider URLs.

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

The destination must not already exist. ExifTool determines which file formats and tags it can read or write. The package exposes scalar writable tags; binary, structured, list-valued, duplicate qualified tags, and filesystem pseudo-tags are read-only in this prototype. A tag marked editable may still be rejected by ExifTool for a particular file or value. A failed write or warning may leave an output file; treat it as unverified. Write support and metadata preservation vary by file format and camera model.

## Example app

Open `Examples/MetadataEditor/MetadataEditor.xcodeproj` in Xcode. Select the `MetadataEditor` scheme. To run on a physical device, select your development team under Signing & Capabilities and change the bundle identifier if necessary.

Choose a file from Files, search or select an editable tag, then tap **Create Copy** and **Share Copy** to save or share the new file. The app imports a working copy into temporary storage and uses a new, unique output filename; it never automatically overwrites the source. Some files are readable but not writable. The app does not edit Photos-library assets in place.

The app and package live in one repository so the app serves as an integration example. A future app can depend on the root package and import `SwiftExifTool` without including the example app.

## Tests and current limits

- `swift test` on macOS checks API input validation; the embedded iOS runtime test is skipped outside iOS.
- `Scripts/test-host-bridge.sh` compiles the same C/Perl bridge against the macOS system Perl and exercises JPEG, RAF, MP3, PNG, and PDF fixture reads, JPEG and RAF copy writes, Unicode, and refusal to overwrite. It does **not** test the iOS Perl binaries.
- The example app was built and linked for generic iOS and arm64 simulator targets with signing disabled. Run the package's iOS tests and test full-sized files from the camera models and editors you use before relying on the iOS build.

The iOS runtime contains the Perl core and selected standard modules, plus statically registered `Fcntl`, `Encode`, `Storable`, and `Digest::MD5` extensions. ExifTool has optional dependencies and some file formats or features may require additional modules or XS extensions. This first build is not a guarantee of full ExifTool coverage on iOS. The Perl cross-compilation configuration was manually adapted and has not been captured in a tested reproducible build. See `ThirdParty/BuildNotes`.

ExifTool's license and Perl's Artistic/GPL licenses are included. `ThirdParty/Sources` contains the upstream Perl and perl-cross source archives. ExifTool source modules are bundled under `Sources/SwiftExifTool/Resources/ExifTool`.

## License

The original SwiftExifTool wrapper and example-app code is licensed under the [MIT License](LICENSE). Bundled ExifTool, Perl, modules, data, test fixtures, and build materials retain their own licenses and notices; see [Third-party notices](THIRD_PARTY_NOTICES.md). The notices are not a completed redistribution-compliance audit.
