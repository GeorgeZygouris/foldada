import CoreGraphics
import Foundation

struct StudioVersion: Identifiable, Sendable {
    let id: UUID
    let name: String
    let date: Date
    let url: URL
    let design: StudioDesign
}

struct StudioVersionDraft: Sendable {
    let name: String
    let image: CGImage
    let settings: StudioTheme.Settings
}

struct RestoredStudioVersion: Sendable {
    let version: StudioVersion
    let image: CGImage
    let settings: StudioTheme.Settings
}

actor StudioVersionStore {
    static let shared = StudioVersionStore(root: URL.applicationSupportDirectory
        .appendingPathComponent("Foldada", isDirectory: true)
        .appendingPathComponent("Versions", isDirectory: true))

    private let root: URL
    private let files = FileManager.default
    private let entryKeys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .creationDateKey, .contentModificationDateKey]

    init(root: URL) {
        self.root = root
    }

    func list(for design: StudioDesign) throws -> [StudioVersion] {
        let directory = directory(for: design)
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let urls = try files.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: Array(entryKeys),
            options: [.skipsHiddenFiles]
        )
        return try urls.compactMap { try entry(for: $0, design: design) }.sorted {
            if $0.date == $1.date { return $0.id.uuidString < $1.id.uuidString }
            return $0.date > $1.date
        }
    }

    func save(_ draft: StudioVersionDraft) throws {
        let data = try StudioTheme.encode(image: draft.image, settings: draft.settings)
        let directory = directory(for: draft.settings.design)
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let label = draft.name.components(separatedBy: .controlCharacters).joined(separator: " ")
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let name = label.isEmpty ? String(localized: "Untitled design") : String(decoding: label.utf8.prefix(128), as: UTF8.self)
        let filename = "\(UUID().uuidString)-\(name)"
        let file = directory.appendingPathComponent(filename).appendingPathExtension(StudioTheme.fileExtension)
        try data.write(to: file, options: .atomic)
    }

    func restore(_ version: StudioVersion) throws -> RestoredStudioVersion {
        try validate(version)
        let (image, settings) = try StudioTheme.load(from: version.url)
        guard settings.design == version.design else { throw StudioVersionError.unavailable }
        return RestoredStudioVersion(version: version, image: image, settings: settings)
    }

    func delete(_ version: StudioVersion) throws {
        try validate(version)
        try files.removeItem(at: version.url)
    }

    private func directory(for design: StudioDesign) -> URL {
        root.appendingPathComponent(design.rawValue, isDirectory: true)
    }

    private func entry(for url: URL, design: StudioDesign) throws -> StudioVersion? {
        guard url.pathExtension == StudioTheme.fileExtension else { return nil }
        let filename = url.deletingPathExtension().lastPathComponent
        guard filename.count > 37,
              let id = UUID(uuidString: String(filename.prefix(36))),
              filename.dropFirst(36).first == "-"
        else { return nil }
        let values = try url.resourceValues(forKeys: entryKeys)
        guard values.isRegularFile == true, values.isSymbolicLink != true else { return nil }
        let date = values.creationDate ?? values.contentModificationDate ?? .distantPast
        return StudioVersion(id: id, name: String(filename.dropFirst(37)), date: date, url: url, design: design)
    }

    private func validate(_ version: StudioVersion) throws {
        guard version.url.deletingLastPathComponent().standardizedFileURL == directory(for: version.design).standardizedFileURL,
              let stored = try entry(for: version.url, design: version.design), stored.id == version.id
        else { throw StudioVersionError.unavailable }
    }
}

enum StudioVersionError: LocalizedError {
    case unavailable

    var errorDescription: String? { String(localized: "This saved version is no longer available.") }
}
