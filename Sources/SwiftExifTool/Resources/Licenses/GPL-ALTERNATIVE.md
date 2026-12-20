# GPL alternative for ExifTool and Perl

SwiftExifTool is a multi-license distribution. Original SwiftExifTool code is
licensed under the root [MIT License](LICENSE). The bundled ExifTool 13.59 and
Perl 5.40.2 components are offered upstream under a choice of the **Perl
Artistic License or GPL**. This package selects and documents the Perl
Artistic License option (`PERL-ARTISTIC-LICENSE`) for its distribution and for
normal app use, including proprietary apps.

## Upstream GPL offer

- **ExifTool 13.59** — Copyright 2003–2026 Phil Harvey. The upstream notice
  states that ExifTool is free software and may be redistributed and/or
  modified under the same terms as Perl itself (either the Perl Artistic
  License or GPL). See `EXIFTOOL-LICENSE`.
- **Perl 5.40.2** — Copyright Larry Wall and contributors. Upstream Perl offers
  the Perl Artistic License or GPL version 1 or later. The GPL version 1 text
  is included as `PERL-GPL-LICENSE`.
- **Bundled Perl modules and XS extensions** — The runtime includes `Fcntl`,
  `Encode`, `Storable`, and `Digest::MD5` built from Perl 5.40.2, along with
  the bundled Perl library files. These retain their individual copyright
  notices; see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for the
  component inventory and separate MD5/Unicode notices.

ExifTool's upstream notice does not name a specific GPL version; it refers to
the same terms as Perl itself. Confirm the applicable GPL version with the
upstream distributions and counsel if you intend to rely on the GPL option.

## Using the GPL option

Recipients may choose the GPL option from the original copyright holders
instead of the Perl Artistic License. If you distribute ExifTool or Perl
under the GPL rather than the Artistic option, you are responsible for
complying with the applicable GPL license, including its copyright/license
notice, source-availability, and redistribution requirements.

The GPL option is **not** the option this package selects or recommends for
closed-source or proprietary app distribution. Commercial apps that want to
keep their own source code proprietary should use the Perl Artistic License
option described in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## Corresponding sources

The upstream source archives used by the bundled runtime are included in
`ThirdParty/Sources/`:

- `perl-5.40.2.tar.gz` — Perl 5.40.2
- `perl-cross-1.6.2.tar.gz` — perl-cross 1.6.2
- ExifTool 13.59 modules are under `Sources/SwiftExifTool/Resources/ExifTool/`;
  ExifTool's upstream source is <https://github.com/exiftool/exiftool/tree/13.59>.

`Scripts/build-perl-runtime.sh` rebuilds `PerlRuntime.xcframework` from the
bundled archives; see `ThirdParty/BuildNotes/README.md` for the recipe and
reproducibility details.

This document is an informational license summary, not legal advice.
