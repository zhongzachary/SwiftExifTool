// SPDX-License-Identifier: MIT
import SwiftUI
import UniformTypeIdentifiers
import SwiftExifTool

@main
struct MetadataEditorApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

@MainActor
final class EditorModel: ObservableObject {
    @Published var document: MetadataDocument?
    @Published var fileName = ""
    @Published var changes: [String: String] = [:]
    @Published var output: URL?
    @Published var isBusy = false
    @Published var error: String?
    private var input: URL?

    func open(_ picked: URL) {
        isBusy = true; error = nil; output = nil
        Task {
            do {
                let result = try await Task.detached(priority: .userInitiated) {
                    let accessed = picked.startAccessingSecurityScopedResource()
                    defer { if accessed { picked.stopAccessingSecurityScopedResource() } }
                    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    let source = folder.appendingPathComponent(picked.lastPathComponent)
                    var coordinationError: NSError?
                    var copyError: Error?
                    NSFileCoordinator().coordinate(readingItemAt: picked, options: [], error: &coordinationError) { url in
                        do { try FileManager.default.copyItem(at: url, to: source) } catch { copyError = error }
                    }
                    if let coordinationError { throw coordinationError }
                    if let copyError { throw copyError }
                    return (source, try SwiftExifTool.readMetadata(at: source))
                }.value
                input = result.0; document = result.1; fileName = picked.lastPathComponent; changes = [:]
            } catch { self.error = error.localizedDescription }
            isBusy = false
        }
    }

    func saveCopy() {
        guard let input, !changes.isEmpty else { return }
        let edits = changes.map { MetadataEdit(tag: $0.key, value: $0.value) }
        let base = input.deletingPathExtension().lastPathComponent
        let ext = input.pathExtension
        let name = "\(base)-edited-\(UUID().uuidString.prefix(8))" + (ext.isEmpty ? "" : ".\(ext)")
        let destination = input.deletingLastPathComponent().appendingPathComponent(name)
        isBusy = true; error = nil; output = nil
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    do { try SwiftExifTool.writeMetadata(edits, from: input, to: destination) }
                    catch { try? FileManager.default.removeItem(at: destination); throw error }
                }.value
                output = destination
            } catch { self.error = error.localizedDescription }
            isBusy = false
        }
    }
}

struct ContentView: View {
    @StateObject private var model = EditorModel()
    @State private var importing = false
    @State private var search = ""
    @State private var selected: MetadataTag?

    var body: some View {
        NavigationStack {
            Group {
                if let doc = model.document {
                    List {
                        Section {
                            LabeledContent("File", value: model.fileName)
                            LabeledContent("Type", value: doc.fileType.isEmpty ? "Unknown" : doc.fileType)
                            if !doc.canWrite { Text("ExifTool can read this file type but does not support writing it.").foregroundStyle(.secondary) }
                            if let warning = doc.warning { Text(warning).font(.caption).foregroundStyle(.orange) }
                        }
                        Section("Metadata") {
                            ForEach(filtered(doc.tags)) { tag in
                                Button { if tag.isEditable { selected = tag } } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack {
                                            Text(tag.label).font(.body)
                                            Spacer()
                                            if model.changes[tag.qualifiedName] != nil { Text("Edited").font(.caption).foregroundStyle(.orange) }
                                            if tag.isEditable { Image(systemName: "pencil").font(.caption).foregroundStyle(.secondary) }
                                        }
                                        Text("\(tag.group):\(tag.name)").font(.caption2).foregroundStyle(.secondary)
                                        Text(model.changes[tag.qualifiedName] ?? tag.value).font(.caption).foregroundStyle(.secondary).lineLimit(3).textSelection(.enabled)
                                    }
                                }.buttonStyle(.plain).disabled(!tag.isEditable)
                            }
                        }
                    }.searchable(text: $search, prompt: "Search metadata")
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text.magnifyingglass").font(.largeTitle)
                        Text("Open a file to view its metadata")
                        Button("Choose File") { importing = true }.buttonStyle(.borderedProminent)
                    }.foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Metadata Editor")
            .toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Open") { importing = true }.disabled(model.isBusy) }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button("Create Copy") { model.saveCopy() }.disabled(model.isBusy || model.changes.isEmpty)
                    Spacer()
                    if let output = model.output { ShareLink(item: output) { Label("Share Copy", systemImage: "square.and.arrow.up") } }
                }
            }
            .overlay { if model.isBusy { ProgressView().padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12)) } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.item]) { result in
                switch result { case .success(let url): model.open(url); case .failure(let error): model.error = error.localizedDescription }
            }
            .sheet(item: $selected) { tag in
                EditTagView(tag: tag, initial: model.changes[tag.qualifiedName] ?? tag.value) { value in
                    if value == tag.value { model.changes.removeValue(forKey: tag.qualifiedName) }
                    else { model.changes[tag.qualifiedName] = value }
                    model.output = nil
                }
            }
            .alert("Unable to complete operation", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
                Button("OK", role: .cancel) { model.error = nil }
            } message: { Text(model.error ?? "") }
        }
    }
    private func filtered(_ tags: [MetadataTag]) -> [MetadataTag] {
        guard !search.isEmpty else { return tags }
        return tags.filter { "\($0.group) \($0.name) \($0.label) \($0.value)".localizedCaseInsensitiveContains(search) }
    }
}

struct EditTagView: View {
    @Environment(\.dismiss) private var dismiss
    let tag: MetadataTag
    let initial: String
    let save: (String) -> Void
    @State private var value = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("\(tag.group):\(tag.name)") { TextField("Value", text: $value, axis: .vertical).lineLimit(3...8).textInputAutocapitalization(.never).autocorrectionDisabled() }
                Text("ExifTool validates values when creating the copy. Some formats and tags have additional restrictions.").font(.caption).foregroundStyle(.secondary)
            }
            .navigationTitle(tag.label).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { save(value); dismiss() } }
            }
            .onAppear { value = initial }
        }
    }
}
