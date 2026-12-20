import Foundation
import CExifPerl

public enum SwiftExifToolError: LocalizedError {
    case invalidFileURL
    case invalidEdit(String)
    case missingResources
    case operationFailed(String)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .invalidFileURL: return "A local file URL is required."
        case .invalidEdit(let detail): return detail
        case .missingResources: return "ExifTool resources are missing."
        case .operationFailed(let message): return message
        case .invalidResponse: return "ExifTool returned an invalid response."
        }
    }
}

public struct MetadataTag: Identifiable, Hashable, Sendable {
    /// The identifier includes an occurrence index. It is stable only for this read.
    public let id: String
    public let group: String
    public let name: String
    public let label: String
    public let value: String
    /// ExifTool recognizes this scalar tag as writable; the actual file may impose further limits.
    public let isEditable: Bool
    public var qualifiedName: String { "\(group):\(name)" }
}

public struct MetadataDocument: Sendable {
    public let fileType: String
    public let canWrite: Bool
    public let warning: String?
    public let tags: [MetadataTag]
}

public struct MetadataEdit: Sendable {
    public let tag: String
    public let value: String
    public init(tag: String, value: String) { self.tag = tag; self.value = value }
}

/// A Swift wrapper around ExifTool. Calls are synchronous and serialized in the embedded interpreter.
public enum SwiftExifTool {
    public static func readMetadata(at url: URL) throws -> MetadataDocument {
        guard url.isFileURL else { throw SwiftExifToolError.invalidFileURL }
        let response = try execute("read", source: url, destination: nil, edits: "")
        let lines = response.components(separatedBy: "\n")
        guard let first = lines.first else { throw SwiftExifToolError.invalidResponse }
        let header = first.components(separatedBy: "\t")
        if header.first == "ERR" { throw SwiftExifToolError.operationFailed(try decodeHex(header.dropFirst().first ?? "")) }
        guard header.count == 4, header[0] == "OK" else { throw SwiftExifToolError.invalidResponse }
        let fileType = try decodeHex(header[1])
        let warning = try decodeHex(header[3])
        var tags: [MetadataTag] = []
        for (index, line) in lines.dropFirst().enumerated() where !line.isEmpty {
            let fields = line.components(separatedBy: "\t")
            guard fields.count == 6, fields[0] == "TAG" else { throw SwiftExifToolError.invalidResponse }
            let group = try decodeHex(fields[1]); let name = try decodeHex(fields[2])
            tags.append(MetadataTag(id: "\(index):\(group):\(name)", group: group, name: name,
                                    label: try decodeHex(fields[3]), value: try decodeHex(fields[4]),
                                    isEditable: fields[5] == "1"))
        }
        let counts = Dictionary(grouping: tags, by: \.qualifiedName).mapValues(\.count)
        tags = tags.map { tag in
            guard tag.isEditable && counts[tag.qualifiedName, default: 0] > 1 else { return tag }
            return MetadataTag(id: tag.id, group: tag.group, name: tag.name, label: tag.label, value: tag.value, isEditable: false)
        }
        return MetadataDocument(fileType: fileType, canWrite: header[2] == "1", warning: warning.isEmpty ? nil : warning, tags: tags)
    }

    /// Writes a new file. The destination must not exist; the caller owns file coordination and access.
    public static func writeMetadata(_ changes: [MetadataEdit], from source: URL, to destination: URL) throws {
        guard source.isFileURL && destination.isFileURL else { throw SwiftExifToolError.invalidFileURL }
        guard !changes.isEmpty else { throw SwiftExifToolError.invalidEdit("Make at least one change.") }
        guard Set(changes.map(\.tag)).count == changes.count else { throw SwiftExifToolError.invalidEdit("A tag can only be edited once.") }
        for edit in changes {
            guard !edit.tag.contains("\0"), !edit.value.contains("\0"), edit.value.utf8.count <= 8192 else {
                throw SwiftExifToolError.invalidEdit("Values must not contain NUL and must be at most 8192 UTF-8 bytes.")
            }
        }
        let payload = changes.map { hex($0.tag) + "\t" + hex($0.value) }.joined(separator: "\n")
        let response = try execute("write", source: source, destination: destination, edits: payload)
        if response == "OK" { return }
        let fields = response.components(separatedBy: "\t")
        if fields.count == 2 && fields[0] == "ERR" { throw SwiftExifToolError.operationFailed(try decodeHex(fields[1])) }
        throw SwiftExifToolError.invalidResponse
    }

    private static func execute(_ operation: String, source: URL, destination: URL?, edits: String) throws -> String {
        guard let base = Bundle.module.resourceURL?.appendingPathComponent("Resources") else { throw SwiftExifToolError.missingResources }
        let exif = base.appendingPathComponent("ExifTool").path
        let perl = base.appendingPathComponent("Perl").path
        var output: UnsafeMutablePointer<CChar>?
        let result = base.path.withCString { app in exif.withCString { exifPath in perl.withCString { perlPath in
            operation.withCString { op in source.path.withCString { src in (destination?.path ?? "").withCString { dst in
                edits.withCString { edit in set_execute(app, exifPath, perlPath, op, src, dst, edit, &output) }
            } } }
        } } }
        defer { if let output { set_free(output) } }
        let text = output.map { String(cString: $0) } ?? "The embedded interpreter did not return a result."
        guard result != 0 else { throw SwiftExifToolError.operationFailed(text) }
        return text
    }

    private static func hex(_ value: String) -> String { value.utf8.map { String(format: "%02x", $0) }.joined() }
    private static func decodeHex(_ value: String) throws -> String {
        guard value.utf8.count.isMultiple(of: 2) else { throw SwiftExifToolError.invalidResponse }
        let bytes = Array(value.utf8); var decoded: [UInt8] = []; decoded.reserveCapacity(bytes.count / 2)
        for offset in stride(from: 0, to: bytes.count, by: 2) {
            guard let n = UInt8(String(decoding: bytes[offset...offset+1], as: UTF8.self), radix: 16) else { throw SwiftExifToolError.invalidResponse }
            decoded.append(n)
        }
        return String(decoding: decoded, as: UTF8.self)
    }
}
