Original upstream source archives used in the experimental iOS build:
- Perl 5.40.2: https://www.cpan.org/src/5.0/perl-5.40.2.tar.gz
- perl-cross 1.6.2: https://github.com/arsv/perl-cross/releases/download/1.6.2/perl-cross-1.6.2.tar.gz

The two archives are included to provide the upstream Perl and perl-cross source corresponding to the bundled runtime and build materials. `Scripts/build-perl-runtime.sh` rebuilds `PerlRuntime.xcframework` from these archives; see `ThirdParty/BuildNotes/README.md` for the recipe and reproducibility details. The package distributes bundled ExifTool and Perl components under the Perl Artistic License option (`PERL-ARTISTIC-LICENSE`); `PERL-GPL-LICENSE` is included for reference to the upstream alternative. The perl-cross release archive does not contain its license files; see `PERL-CROSS-LICENSE.txt` and the root `THIRD_PARTY_NOTICES.md`.
