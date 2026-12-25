import Foundation
import ImageIO
import UniformTypeIdentifiers

struct LibraryImage: Identifiable, Hashable, Sendable {
    let url: URL
    let modified: Date
    /// A localized name, set only for images that ship with Foldada.
    var title: String?

    var id: Self { self }
    var name: String { title ?? url.deletingPathExtension().lastPathComponent }
    var isBuiltIn: Bool { title != nil }
}

struct LibrarySection: Identifiable, Equatable, Sendable {
    /// Path below the library folder, empty for the folder itself.
    let path: String
    let images: [LibraryImage]
    /// A localized name, set only for sections that ship with Foldada.
    var title: String?

    var id: String { path }
}

struct LibraryContents: Equatable, Sendable {
    var sections: [LibrarySection] = []
    var isTruncated = false
}

enum StudioLibrary {
    static let maximumImages = 2000

    private static let imageTypes = Set((CGImageSourceCopyTypeIdentifiers() as? [String]) ?? [])

    /// Lists the readable images in a folder and its subfolders without changing or copying them.
    static func scan(_ folder: URL, limit: Int = maximumImages) throws -> LibraryContents {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .contentTypeKey, .contentModificationDateKey]
        // Report a missing or unreadable folder instead of showing it as empty.
        _ = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        guard let files = FileManager.default.enumerator(
            at: folder, includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants], errorHandler: { _, _ in true }
        ) else { throw CocoaError(.fileReadUnknown) }

        var contents = LibraryContents()
        var icons: [LibraryImage] = []
        var images: [LibraryImage] = []
        for case let url as URL in files {
            try Task.checkCancellation()
            guard let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true,
                  let type = values.contentType, type.conforms(to: .image), imageTypes.contains(type.identifier)
            else { continue }
            guard images.count + icons.count < limit else {
                contents.isTruncated = true
                break
            }
            let image = LibraryImage(url: url, modified: values.contentModificationDate ?? .distantPast)
            if type == .icns { icons.append(image) } else { images.append(image) }
        }

        // Icon packs often ship each design twice, so an ICNS file yields to an image of the same name.
        let names = Set(images.map(\.name))
        images += icons.filter { !names.contains($0.name) }

        let root = folder.standardizedFileURL.pathComponents.count
        contents.sections = Dictionary(grouping: images) { image in
            image.url.standardizedFileURL.deletingLastPathComponent().pathComponents.dropFirst(root).joined(separator: "/")
        }
        .map { path, images in
            LibrarySection(path: path, images: images.sorted {
                $0.url.lastPathComponent.localizedStandardCompare($1.url.lastPathComponent) == .orderedAscending
            })
        }
        .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
        return contents
    }

    /// The square images, which Foldada treats as icons, or every image when none is square.
    static func icons(in sections: [LibrarySection]) -> [LibrarySection] {
        let icons = sections.compactMap { section -> LibrarySection? in
            let images = section.images.filter { isSquare($0.url) }
            return images.isEmpty ? nil : LibrarySection(path: section.path, images: images)
        }
        return icons.isEmpty ? sections : icons
    }

    private static func isSquare(_ url: URL) -> Bool {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int
        else { return false }
        return width == properties[kCGImagePropertyPixelHeight] as? Int
    }
}

/// Remembers one user-selected folder with read-only access.
struct LibraryFolderStore {
    private static let key = "LibraryFolderBookmark"
    let defaults: UserDefaults

    var hasFolder: Bool { defaults.data(forKey: Self.key) != nil }

    func save(_ folder: URL) throws {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let bookmark = try folder.bookmarkData(
            options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
            includingResourceValuesForKeys: nil, relativeTo: nil
        )
        defaults.set(bookmark, forKey: Self.key)
    }

    func resolve() throws -> URL? {
        guard let bookmark = defaults.data(forKey: Self.key) else { return nil }
        var stale = false
        let folder = try URL(
            resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
            relativeTo: nil, bookmarkDataIsStale: &stale
        )
        if stale { try? save(folder) }
        return folder
    }

    func remove() {
        defaults.removeObject(forKey: Self.key)
    }
}
