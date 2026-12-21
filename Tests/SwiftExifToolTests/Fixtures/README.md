# ExifTool test fixtures

These fixtures are from the ExifTool 13.59 verification test images in
`t/images/` (<https://github.com/exiftool/exiftool/tree/13.59>) and are covered
by ExifTool's copyright and license terms; see the repository-root
`THIRD_PARTY_NOTICES.md`. They are used only by the test target and are not
copied into the SwiftExifTool app resource bundle.

Included camera/brand coverage:

- Sony: `Sony.jpg` (JPEG; ExifTool 13.59 does not include a Sony ARW fixture)
- Canon: `Canon1DmkIII.jpg` (JPEG), `CanonRaw.cr2` (CR2), `CanonRaw.cr3` (CR3)
- Nikon: `NikonD70.jpg` (JPEG), `Nikon.nef` (NEF, see modification note below)
- Fujifilm: `FujiFilm.jpg` (JPEG), `FujiFilm.raf` (RAF)
- Panasonic: `Panasonic.jpg` (JPEG), `Panasonic.rw2` (RW2)
- Olympus: `OlympusE1.jpg` (JPEG; ExifTool 13.59 does not include an ORF fixture)
- Sigma: `Sigma.jpg` (JPEG), `SigmaDP2.x3f` (X3F)
- Pentax: `Pentax.jpg` (JPEG)
- Smartphones/computational photography: `Apple.jpg`, `Google.jpg`
- Other common formats: `QuickTime.heic` (HEIF), `DNG.dng` (DNG)

ExifTool 13.59's test image set does not include Leica fixtures, Sony ARW raw
files, or Olympus ORF raw files. Those should be added here if small,
appropriately licensed samples become available.

## Nikon.nef modification

`Nikon.nef` is derived from `t/images/Nikon.nef` from ExifTool 13.59. Its
synthetic IFD0 preview dimensions were adjusted to 2x3 with `RowsPerStrip=3`
so the 18-byte dummy strip satisfies ExifTool's standard writer validation
without requiring `IgnoreMinorErrors`. The camera Make/Model and remaining
Nikon metadata are preserved.
