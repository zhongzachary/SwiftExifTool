# Third-party notices

SwiftExifTool is a multi-license distribution. The root [MIT license](LICENSE)
applies to original SwiftExifTool wrapper and example-app code, not to the
third-party files, data, test fixtures, archives, headers, or binary libraries
identified below. Preserve their notices and applicable licenses when
redistributing this repository or an app that includes these components.

This document is an inventory of identified components, not a completed legal
or license-compliance audit. The vendored Perl modules, data files, and static
binary can include material with additional copyright holders and terms.
Review the original notices and the actual source and build configuration before
redistribution.

## ExifTool 13.59

- Author and copyright: Phil Harvey, copyright 2003–2026.
- Location: `Sources/SwiftExifTool/Resources/ExifTool/`. Test fixtures in
  `Tests/HostBridge/` and `Tests/SwiftExifToolTests/FujiFilm.raf` were copied
  from the ExifTool test distribution; verify their individual provenance and
  redistribution terms before distributing them separately.
- Upstream: <https://github.com/exiftool/exiftool/tree/13.59>.
- The upstream README says ExifTool may be redistributed and modified under
  the same terms as Perl itself: the Perl Artistic License or the GPL. The
  Perl Artistic License is included as `PERL-ARTISTIC-LICENSE`.
  `EXIFTOOL-LICENSE` contains a copy of GPL version 3; its presence is not a
  statement that ExifTool is GPLv3-only. See the upstream README for its
  licensing statement.

## Perl 5.40.2 and bundled modules

- Perl is copyright Larry Wall and contributors; individual bundled modules
  have their own copyright notices and may have additional or different terms.
- Locations: `PerlRuntime.xcframework/` contains the static iOS Perl core and
  XS extensions; `Sources/SwiftExifTool/Resources/Perl/` contains Perl library
  files and data; `ThirdParty/Sources/perl-5.40.2.tar.gz` contains the original
  upstream source archive. Source headers are included in the XCFramework.
- Upstream: <https://www.cpan.org/src/5.0/perl-5.40.2.tar.gz>.
- Perl's upstream license offers the Perl Artistic License or GPL version 1 or
  later. Copies are in `PERL-ARTISTIC-LICENSE` and `PERL-GPL-LICENSE`.
  Retain the individual notices in the source modules and review their terms.
- The binary was built with manually adjusted cross-compilation configuration.
  The archive is the original upstream source, not a representation that all
  modifications and generated inputs needed to reproduce the shipped binary
  are fully captured. See `ThirdParty/BuildNotes/README.md` and review source
  availability and modification obligations before distribution.

## Perl XS extensions

The runtime statically registers `Fcntl` 1.18, `Encode` 3.21, `Storable`
3.32, and `Digest::MD5` 2.58_01, built from Perl 5.40.2. Their Perl modules and underlying XS
sources carry their own copyright and licensing notices in the upstream Perl
source archive and bundled module files. In particular:

- `Encode` identifies Dan Kogai and others and is distributed under the same
  terms as Perl; see `Sources/SwiftExifTool/Resources/Perl/Encode.pm`.
- `Storable` identifies Raphael Manfredi, Perl contributors, cPanel, and
  Reini Urban; see `Sources/SwiftExifTool/Resources/Perl/Storable.pm` and its
  upstream sources.
- `Digest::MD5` is derived from the RSA Data Security, Inc. MD5 Message-Digest
  Algorithm reference implementation. Its notice and attribution conditions
  are reproduced in `ThirdParty/Digest-MD5-NOTICE.txt` and in
  `Sources/SwiftExifTool/Resources/Perl/Digest/MD5.pm`.

## Unicode data

`Sources/SwiftExifTool/Resources/Perl/unicore/` contains Unicode Character
Database data included with Perl. Its `ReadMe.txt` identifies Unicode 15.0.0
and copyright 2022 Unicode, Inc. Retain notices in the individual files.
The Unicode data and software permission notice is reproduced in
`ThirdParty/UNICODE-DATA-LICENSE.txt`. See also
<https://www.unicode.org/copyright.html>.

## perl-cross 1.6.2 and build notes

- Location: `ThirdParty/Sources/perl-cross-1.6.2.tar.gz` and the modified
  `configure_*.sh` snapshots under `ThirdParty/BuildNotes/`.
- Upstream: <https://github.com/arsv/perl-cross>.
- The upstream project's license states GPL version 1 or later or the
  Artistic License. The upstream license statement is reproduced in
  `ThirdParty/PERL-CROSS-LICENSE.txt`; the underlying Perl license texts are
  in `PERL-GPL-LICENSE` and `PERL-ARTISTIC-LICENSE`. The release archive
  bundled here does not itself contain these license files. The statement was
  taken from the upstream project; its applicability to this release snapshot
  has not been independently verified.
- The build notes identify local adaptations, but do not constitute a
  complete reproducible recipe or a file-by-file modification record.
  Review them against the upstream source before redistribution.
- The Mach-O `readelf` shim was informed by
  <https://github.com/berendo/perl-ios-build-scripts>. No license was found
  in that upstream repository during preparation of this notice; assess the
  shim's provenance and applicable rights before redistributing it.
