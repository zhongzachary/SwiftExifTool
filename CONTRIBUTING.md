# Contributing

Issues and pull requests are welcome.

## Development checks

Before opening a pull request, run the relevant checks from the repository
root:

```sh
# Host bridge behavior using the system Perl
Scripts/test-host-bridge.sh

# macOS package input-validation tests
swift test

# arm64 iOS Simulator package tests (requires an installed simulator)
Scripts/test-ios-simulator.sh

# License resource synchronization
Scripts/sync-license-resources.sh --check
```

If you change the bundled Perl runtime, update `PerlRuntime.xcframework` with:

```sh
Scripts/build-perl-runtime.sh --install
Scripts/test-ios-simulator.sh
```

The runtime build requires Xcode with both iPhoneOS and iPhoneSimulator SDKs.
See `ThirdParty/BuildNotes/README.md` for details.

## Runtime and licensing changes

- Changes to the embedded Perl/ExifTool runtime must keep the license and
  third-party notice files in sync. Run `Scripts/sync-license-resources.sh`
  after editing license files.
- Do not strip copyright notices from bundled Perl or ExifTool files.
- Keep `THIRD_PARTY_NOTICES.md` and `GPL-ALTERNATIVE.md` accurate when adding
  or updating bundled components.
- Test files from external distributions must have their provenance documented.

## Pull requests

Keep changes focused and describe:
- the behavior changed,
- the file types or platforms tested,
- whether the runtime XCFramework was rebuilt and the resulting hashes.
