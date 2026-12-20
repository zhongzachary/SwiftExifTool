// SPDX-License-Identifier: MIT
import XCTest
@testable import SwiftExifTool

final class SwiftExifToolTests: XCTestCase {
    func testRejectsInvalidInputs() {
        let local = URL(fileURLWithPath: "/tmp/example.raf")
        XCTAssertThrowsError(try SwiftExifTool.readMetadata(at: URL(string: "https://example.com/a.jpg")!))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([], from: local, to: local))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "a\0b")], from: local, to: local))
        XCTAssertThrowsError(try SwiftExifTool.writeMetadata([MetadataEdit(tag: "IFD0:Artist", value: "a"), MetadataEdit(tag: "IFD0:Artist", value: "b")], from: local, to: local))
    }

    func testRAFReadAndCopy() throws {
        #if !os(iOS)
        throw XCTSkip("The embedded runtime requires iOS or iPadOS.")
        #else
        let source = try XCTUnwrap(Bundle.module.url(forResource: "FujiFilm", withExtension: "raf"))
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
}
