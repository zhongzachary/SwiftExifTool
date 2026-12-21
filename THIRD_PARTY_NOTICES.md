# Third-party notices

SwiftExifTool is a multi-license distribution. The root [MIT license](LICENSE)
applies to original SwiftExifTool code (the Swift wrapper, C bridge, Perl app
module, scripts, tests, and example app), not to the third-party files, data,
test fixtures, archives, headers, or binary libraries identified below.
Preserve their notices and applicable licenses when redistributing this
repository or an app that includes these components.

## Selected license for the embedded runtime

The bundled ExifTool 13.59 and Perl 5.40.2 components are dual-licensed
upstream under the **Perl Artistic License or GPL**. This package distributes
and documents those components under the **Perl Artistic License** option in
`PERL-ARTISTIC-LICENSE`. The upstream GPL alternative remains available from
the original copyright holders; a copy of GPL version 1 is included as
`PERL-GPL-LICENSE` for reference and summarized in
[GPL-ALTERNATIVE.md](GPL-ALTERNATIVE.md), but the GPL option is not the one
this package selects or recommends for normal app distribution.

Commercial and proprietary apps are permitted when the Artistic License terms
are followed. The app's own source code does not need to be shared merely
because it embeds the package. See the app distribution checklist below.

## ExifTool 13.59

- Author and copyright: Phil Harvey, copyright 2003–2026.
- Location: `Sources/SwiftExifTool/Resources/ExifTool/`.
- License: free software under the same terms as Perl itself, either the Perl
  Artistic License or GPL. The selected option for this package is the Perl
  Artistic License. See `EXIFTOOL-LICENSE` and `PERL-ARTISTIC-LICENSE`.
- Upstream: <https://github.com/exiftool/exiftool/tree/13.59>.
- Test fixtures in `Tests/HostBridge/` and `Tests/SwiftExifToolTests/Fixtures/`
  are part of the ExifTool 13.59 test distribution (with the documented
  `Nikon.nef` fixture adjustment in that directory) and are covered by
  ExifTool's copyright and license terms. Test fixtures are not copied into
  the SwiftExifTool app resource bundle.

## Perl 5.40.2 and bundled modules

- Perl is copyright Larry Wall and contributors; individual bundled files
  retain their copyright notices.
- Locations: `PerlRuntime.xcframework/` contains the static iOS Perl core and
  XS extensions; `Sources/SwiftExifTool/Resources/Perl/` contains Perl library
  files and data; `ThirdParty/Sources/perl-5.40.2.tar.gz` contains the original
  upstream source archive. Source headers are included in the XCFramework.
- Upstream: <https://www.cpan.org/src/5.0/perl-5.40.2.tar.gz>.
- License: Perl's upstream license offers the Perl Artistic License or GPL
  version 1 or later. This package documents and distributes its bundled Perl
  files and data under the selected Perl Artistic License option
  (`PERL-ARTISTIC-LICENSE`); retain the copyright notices in those files.
- The binary can be rebuilt from the bundled Perl and perl-cross source
  archives with `Scripts/build-perl-runtime.sh`; see
  `ThirdParty/BuildNotes/README.md` for the build recipe, patched perl-cross
  configuration/scripts, compiler flags, and reproducibility details.

## Perl XS extensions

The runtime statically registers `Fcntl` 1.18, `Encode` 3.21, `Storable`
3.32, and `Digest::MD5` 2.58_01, built from Perl 5.40.2. Their Perl modules and
underlying XS sources carry their own copyright and licensing notices in the
upstream Perl source archive and bundled module files. The selected Artistic
License option and the notices in those modules apply. In particular:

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
  `configure_*.sh` snapshots under `ThirdParty/BuildNotes/`. These build
  materials are not copied into the app runtime bundle.
- Upstream: <https://github.com/arsv/perl-cross>.
- The upstream project is licensed under GPL version 1 or later or the
  Artistic License. The upstream license statement is reproduced in
  `ThirdParty/PERL-CROSS-LICENSE.txt`; the Perl license texts are in
  `PERL-GPL-LICENSE` and `PERL-ARTISTIC-LICENSE`. The bundled release archive
  omits license files, so these copies are supplied at the package root.
- The build recipe is captured in `Scripts/build-perl-runtime.sh` together
  with the patched perl-cross scripts and configuration snapshots in
  `ThirdParty/BuildNotes/`.
- The Mach-O `readelf` compatibility shim (`ThirdParty/BuildNotes/readelf`) is
  original MIT-licensed code written for this package. It is used only during
  the runtime build and is not copied into the app runtime bundle.

## App distribution checklist

1. **Keep the notices.** Preserve copyright and license notices in the
   bundled Perl/ExifTool resources and include the applicable license texts in
   the app's acknowledgements, licenses screen, or accompanying
   documentation. The package includes copies of these files in the
   SwiftExifTool resource bundle under `Licenses/` so an app can expose them
   without duplicating the text.
2. **Attribute the components.** Identify SwiftExifTool, ExifTool 13.59, Perl
   5.40.2, the relevant bundled modules, MD5, and Unicode data in the app's
   third-party acknowledgements.
3. **Follow the Perl Artistic License option.** If distributing a proprietary
   app, rely on the Artistic License rather than the GPL option. Include the
   Artistic License text, provide standard-version/source information where
   required for object-code distribution, and comply with the Artistic
   modification and source-availability conditions if you modify bundled
   ExifTool, Perl, or module files.
4. **Do not imply endorsement or ownership.** Do not use the names of the
   copyright holders to endorse or promote the app without permission, and do
   not represent ExifTool, Perl, or SwiftExifTool as your own product.
5. **Keep the documentation.** Include the license texts and notices with the
   distributed app. This document is an implementation guide, not legal advice;
   the app publisher remains responsible for its final distribution.
