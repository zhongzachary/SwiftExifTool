// SPDX-License-Identifier: MIT
import XCTest
@testable import SwiftExifTool

private struct Fixture {
    let fileName: String
    let fileType: String
    let make: String?
}

final class SwiftExifToolTests: XCTestCase {
    private let fixtures: [Fixture] = [
        Fixture(fileName: "Sony.jpg", fileType: "JPEG", make: "SONY"),
        Fixture(fileName: "Canon1DmkIII.jpg", fileType: "JPEG", make: "Canon"),
        Fixture(fileName: "CanonRaw.cr2", fileType: "CR2", make: "Canon"),
        Fixture(fileName: "CanonRaw.cr3", fileType: "CR3", make: "Canon"),
        Fixture(fileName: "NikonD70.jpg", fileType: "JPEG", make: "NIKON"),
        Fixture(fileName: "Nikon.nef", fileType: "NEF", make: "NIKON"),
        Fixture(fileName: "FujiFilm.jpg", fileType: "JPEG", make: "FUJIFILM"),
        Fixture(fileName: "FujiFilm.raf", fileType: "RAF", make: "FUJIFILM"),
        Fixture(fileName: "Panasonic.jpg", fileType: "JPEG", make: "Panasonic"),
        Fixture(fileName: "Panasonic.rw2", fileType: "RW2", make: "Panasonic"),
        Fixture(fileName: "OlympusE1.jpg", fileType: "JPEG", make: "OLYMPUS"),
        Fixture(fileName: "Sigma.jpg", fileType: "JPEG", make: "SIGMA"),
        Fixture(fileName: "SigmaDP2.x3f", fileType: "X3F", make: "SIGMA"),
        Fixture(fileName: "Pentax.jpg", fileType: "JPEG", make: "PENTAX"),
        Fixture(fileName: "Apple.jpg", fileType: "JPEG", make: "Apple"),
        Fixture(fileName: "Google.jpg", fileType: "JPEG", make: "Google"),
        Fixture(fileName: "QuickTime.heic", fileType: "HEIF", make: nil),
        Fixture(fileName: "DNG.dng", fileType: "DNG", make: "Canon")
    ]

    private func fixtureURL(_ fileName: String) throws -> URL {
        let base = try XCTUnwrap(Bundle.module.resourceURL)
        let url = base.appendingPathComponent("Fixtures").appendingPathComponent(fileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), "Missing fixture \(fileName)")
        return url
    }

    func testRejectsInvalidInputs() {
        let local = URL(fileURLWithPath: "/tmp/example.raf")
        XCTAssertThrowsError(try SwiftExifTool.readMetadata(at: URL(string: "https://example.com/a.jpg")!))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([], from: local, to: local))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "a\0b")], from: local, to: local))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "a"), MetadataEdit(tag: "IFD0:Artist", value: "b")], from: local, to: local))
    }

    func testRAFReadAndCopy() throws {
        #if !(os(iOS) || os(macOS))
        throw XCTSkip("The embedded runtime requires iOS, iPadOS, or macOS.")
        #else
        let source = try fixtureURL("FujiFilm.raf")
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let original = try Data(contentsOf: source)
        let document = try SwiftExifTool.readMetadata(at: source)
        XCTAssertEqual(document.fileType, "RAF")
        XCTAssertFalse(document.tags.isEmpty)
        let dest = dir.appendingPathComponent("edited.raf")
        try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "Test Artist")], from: source, to: dest)
        XCTAssertEqual(try Data(contentsOf: source), original)
        let output = try SwiftExifTool.readMetadata(at: dest)
        XCTAssertTrue(output.tags.contains { $0.name == "Artist" && $0.value == "Test Artist" })
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "Another")], from: source, to: dest))
        try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "Overwritten Artist")], from: source, to: dest, allowOverwrite: true)
        let overwritten = try SwiftExifTool.readMetadata(at: dest)
        XCTAssertTrue(overwritten.tags.contains { $0.name == "Artist" && $0.value == "Overwritten Artist" })
        XCTAssertEqual(try Data(contentsOf: source), original)
        #endif
    }

    func testExifToolImageAndRawFixturesReadAndEdit() {
        #if !(os(iOS) || os(macOS))
        throw XCTSkip("The embedded runtime requires iOS, iPadOS, or macOS.")
        #else
        for fixture in fixtures {
            do {
                try verifyFixture(fixture)
            } catch {
                XCTFail("\(fixture.fileName): \(error)")
            }
        }
        #endif
    }

    private func verifyFixture(_ fixture: Fixture) throws {
        let source = try fixtureURL(fixture.fileName)
        let original = try Data(contentsOf: source)
        let document = try SwiftExifTool.readMetadata(at: source)
        XCTAssertEqual(document.fileType, fixture.fileType, fixture.fileName)
        XCTAssertFalse(document.tags.isEmpty, "\(fixture.fileName) returned no tags")
        if let make = fixture.make {
            XCTAssertTrue(
                document.tags.contains { $0.name == "Make" && $0.value.localizedCaseInsensitiveContains(make) },
                "\(fixture.fileName) did not report Make containing \(make)"
            )
        }

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let destination = dir.appendingPathComponent("edited-\(fixture.fileName)")
        let value = "SwiftExifTool \(fixture.make ?? "Test") 中文"
        try SwiftExifTool.writeMetadata([
            MetadataEdit(tag: "IFD0:Artist", value: value)
        ], from: source, to: destination)
        XCTAssertEqual(try Data(contentsOf: source), original, "\(fixture.fileName) source was modified")
        let edited = try SwiftExifTool.readMetadata(at: destination)
        XCTAssertEqual(edited.fileType, fixture.fileType, "\(fixture.fileName) output file type changed")
        XCTAssertTrue(
            edited.tags.contains { $0.name == "Artist" && $0.value == value },
            "\(fixture.fileName) edited Artist value was not found"
        )
        if let make = fixture.make {
            XCTAssertTrue(
                edited.tags.contains { $0.name == "Make" && $0.value.localizedCaseInsensitiveContains(make) },
                "\(fixture.fileName) lost Make after editing"
            )
        }
    }
}
