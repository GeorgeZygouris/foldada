import AppKit
import CryptoKit
import Foundation

struct FinderItemIdentity: Codable, Equatable, Hashable {
    let device: UInt64
    let inode: UInt64
    let birthSeconds: Int64
    let birthNanoseconds: Int64

    init(_ info: StudioFinderItemInfo) {
        device = info.device
        inode = info.inode
        birthSeconds = info.birthSeconds
        birthNanoseconds = info.birthNanoseconds
    }
}

struct FinderIconTarget: Identifiable {
    let id = UUID()
    let url: URL
    let identity: FinderItemIdentity?
    let exclusion: String?
    /// The applied Foldada change whose icon this item still shows.
    var replacedChange: UUID?
    var isDirectory = true
    /// The chosen folder that gives access to this item, when the item itself was not chosen.
    var folder: URL?

    var name: String { url.lastPathComponent }
}

/// Changes made together, so they can also be undone together.
struct FinderIconBatch: Codable, Hashable {
    let id: UUID
    let name: String
}

struct FinderIconChange: Codable, Identifiable {
    enum Status: String, Codable {
        case pending, applied, restored, unchanged

        var canRecover: Bool { self == .pending || self == .applied }

        var label: String {
            switch self {
            case .pending: String(localized: "Needs review")
            case .applied: String(localized: "Applied")
            case .restored: String(localized: "Restored")
            case .unchanged: String(localized: "Unchanged")
            }
        }
    }

    let id: UUID
    let name: String
    let date: Date
    let identity: FinderItemIdentity
    let originalAppearance: String
    var bookmark: Data?
    var appliedAppearance: String?
    var status: Status
    var batch: FinderIconBatch?
}

enum FinderIconError: LocalizedError {
    case unsupported
    case custom
    case changed
    case access
    case unverified

    var errorDescription: String? {
        switch self {
        case .unsupported: String(localized: "Choose an ordinary writable folder or file on local APFS in your home folder.")
        case .custom: String(localized: "The item already has a custom icon or existing icon data.")
        case .changed: String(localized: "The item or its icon changed since it was checked.")
        case .access: String(localized: "Foldada could not access the item or its saved permission has expired.")
        case .unverified: String(localized: "Foldada could not verify the icon change. Its recovery record has been kept.")
        }
    }
}

@MainActor
final class FinderIconChanges {
    static let shared = FinderIconChanges(directory: URL.applicationSupportDirectory
        .appendingPathComponent("Foldada", isDirectory: true)
        .appendingPathComponent("Finder Icon Changes", isDirectory: true))

    private let directory: URL
    private let workspace = NSWorkspace.shared
    private let files = FileManager.default

    init(directory: URL) {
        self.directory = directory
    }

    func inspect(_ url: URL) -> FinderIconTarget {
        do {
            return try withAccess(url) {
                let item = try readItem(url)
                let identity = FinderItemIdentity(item)
                var target = FinderIconTarget(url: url, identity: identity, exclusion: nil, isDirectory: item.isDirectory != 0)
                if item.hasCustomIcon != 0 || item.hasIconData != 0 {
                    guard let change = try studioChange(for: item, at: url) else { throw FinderIconError.custom }
                    target.replacedChange = change.id
                }
                return target
            }
        } catch {
            return FinderIconTarget(url: url, identity: nil, exclusion: error.localizedDescription)
        }
    }

    /// Accepts only an item without a custom icon, reached through a chosen folder.
    func inspectDefault(_ url: URL, in folder: URL) throws -> FinderIconTarget {
        try withAccess(folder) {
            let item = try defaultItem(url)
            return FinderIconTarget(
                url: url, identity: FinderItemIdentity(item), exclusion: nil,
                isDirectory: item.isDirectory != 0, folder: folder
            )
        }
    }

    func expectedAppearance(for image: CGImage, isDirectory: Bool = true) throws -> String {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let sample = directory.appendingPathComponent(".sample-" + UUID().uuidString, isDirectory: isDirectory)
        if isDirectory {
            try files.createDirectory(at: sample, withIntermediateDirectories: false)
        } else {
            try Data().write(to: sample, options: .withoutOverwriting)
        }
        defer { try? files.removeItem(at: sample) }
        guard workspace.setIcon(nativeIcon(image), forFile: sample.path, options: []) else {
            throw FinderIconError.unverified
        }
        return try appearance(at: sample)
    }

    func apply(
        _ image: CGImage, expectedAppearance: String, to target: FinderIconTarget, batch: FinderIconBatch? = nil
    ) throws -> FinderIconChange {
        try withAccess(target.folder ?? target.url) {
            if let id = target.replacedChange {
                // Return to the original icon first so the new record can restore it too.
                var replaced = try read(id)
                guard replaced.status == .applied, isTarget(of: replaced, try readItem(target.url), at: target.url) else { throw FinderIconError.changed }
                try restore(&replaced, at: target.url)
            }
            let item = try defaultItem(target.url)
            let identity = FinderItemIdentity(item)
            guard identity == target.identity else { throw FinderIconError.changed }
            let originalAppearance = try appearance(at: target.url)
            let bookmark = try target.url.bookmarkData(
                options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil
            )
            var record = FinderIconChange(
                id: UUID(), name: target.name, date: Date(), identity: identity,
                originalAppearance: originalAppearance, bookmark: bookmark, appliedAppearance: expectedAppearance, status: .pending,
                batch: batch
            )
            try write(record)

            let verified = try defaultItem(target.url)
            guard FinderItemIdentity(verified) == identity else { throw FinderIconError.changed }
            guard workspace.setIcon(nativeIcon(image), forFile: target.url.path, options: []) else {
                if let current = try? readItem(target.url),
                   FinderItemIdentity(current) == identity, current.hasCustomIcon == 0, current.hasIconData == 0,
                   (try? appearance(at: target.url)) == originalAppearance {
                    try finish(&record, as: .unchanged)
                }
                throw FinderIconError.unverified
            }
            let current = try readItem(target.url)
            let appliedAppearance = try appearance(at: target.url)
            guard FinderItemIdentity(current) == identity, current.hasCustomIcon != 0,
                  appliedAppearance == expectedAppearance, appliedAppearance != originalAppearance
            else { throw FinderIconError.unverified }
            record.status = .applied
            try write(record)
            return record
        }
    }

    func restore(_ change: FinderIconChange) throws {
        var record = try read(change.id)
        guard record.status.canRecover, let bookmark = record.bookmark else { throw FinderIconError.changed }
        var stale = false
        let url = try URL(
            resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
            relativeTo: nil, bookmarkDataIsStale: &stale
        )
        try withAccess(url) {
            // Saving a document can replace the file and make its bookmark stale.
            guard try !stale || readItem(url).isDirectory == 0 else { throw FinderIconError.access }
            try restore(&record, at: url)
        }
    }

    private func restore(_ record: inout FinderIconChange, at url: URL) throws {
        let item = try readItem(url)
        guard isTarget(of: record, item, at: url) else { throw FinderIconError.changed }
        let isFile = item.isDirectory == 0
        let currentAppearance = try appearance(at: url)
        // A file's standard icon can change with its default app, so its Finder state decides.
        if item.hasCustomIcon == 0, item.hasIconData == 0,
           isFile || currentAppearance == record.originalAppearance {
            try finish(&record, as: record.status == .pending ? .unchanged : .restored)
            return
        }
        guard let applied = record.appliedAppearance, item.hasCustomIcon != 0,
              currentAppearance == applied else { throw FinderIconError.changed }
        guard workspace.setIcon(nil, forFile: url.path, options: []) else { throw FinderIconError.unverified }
        if isFile { StudioRemoveEmptyResourceFork(url.path) }
        let restored = try readItem(url)
        guard FinderItemIdentity(restored) == FinderItemIdentity(item),
              restored.hasCustomIcon == 0, restored.hasIconData == 0,
              try isFile || appearance(at: url) == record.originalAppearance else { throw FinderIconError.unverified }
        try finish(&record, as: .restored)
    }

    /// Files also match by saved location, because apps often replace a file when saving it.
    private func isTarget(of record: FinderIconChange, _ item: StudioFinderItemInfo, at url: URL) -> Bool {
        if FinderItemIdentity(item) == record.identity { return true }
        guard item.isDirectory == 0, let bookmark = record.bookmark else { return false }
        var stale = false
        let saved = try? URL(
            resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
            relativeTo: nil, bookmarkDataIsStale: &stale
        )
        return saved?.standardizedFileURL.path == url.standardizedFileURL.path
    }

    private func studioChange(for item: StudioFinderItemInfo, at url: URL) throws -> FinderIconChange? {
        let current = try appearance(at: url)
        return try history().first {
            $0.status == .applied && $0.appliedAppearance == current && isTarget(of: $0, item, at: url)
        }
    }

    func history() throws -> [FinderIconChange] {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let urls = try files.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        let ids = urls.compactMap { url -> UUID? in
            guard url.pathExtension == "plist" else { return nil }
            return UUID(uuidString: url.deletingPathExtension().lastPathComponent)
        }
        return try ids.map(read).sorted { $0.date > $1.date }
    }

    // FileManager returns the app container as the home folder inside App Sandbox.
    private var accountHome: URL? {
        guard let path = getpwuid(getuid())?.pointee.pw_dir else { return nil }
        return URL(fileURLWithPath: String(cString: path), isDirectory: true)
            .resolvingSymlinksInPath().standardizedFileURL
    }

    private func readItem(_ url: URL) throws -> StudioFinderItemInfo {
        guard url.isFileURL,
              let home = accountHome,
              url.standardizedFileURL.path == url.resolvingSymlinksInPath().standardizedFileURL.path
        else { throw FinderIconError.unsupported }

        let path = url.standardizedFileURL.path
        let homePrefix = home.path + "/"
        let temporaryPrefix = "/private/tmp/"
        let prefix: String
        if path.hasPrefix(homePrefix) {
            prefix = homePrefix
        } else if path.hasPrefix(temporaryPrefix) {
            prefix = temporaryPrefix
        } else {
            throw FinderIconError.unsupported
        }
        let components = path.dropFirst(prefix.count).split(separator: "/")
        let packageExtensions: Set<String> = ["app", "appex", "bundle", "component", "framework", "kext", "pkg", "plugin", "xpc"]
        guard !components.isEmpty, components.first?.lowercased() != "library",
              components.allSatisfy({ part in
                  !part.hasPrefix(".") && !packageExtensions.contains((String(part) as NSString).pathExtension.lowercased())
              }) else { throw FinderIconError.unsupported }
        var parent = url.deletingLastPathComponent()
        while parent.path.count >= prefix.count {
            let flags = try parent.resourceValues(forKeys: [.isPackageKey, .isUbiquitousItemKey])
            guard flags.isPackage != true, flags.isUbiquitousItem != true else { throw FinderIconError.unsupported }
            parent = parent.deletingLastPathComponent()
        }
        let values = try url.resourceValues(forKeys: [.isAliasFileKey, .isPackageKey, .isUbiquitousItemKey, .isWritableKey])
        guard values.isAliasFile != true, values.isPackage != true, values.isUbiquitousItem != true,
              values.isWritable == true else { throw FinderIconError.unsupported }
        var info = StudioFinderItemInfo()
        guard StudioReadFinderItemInfo(path, &info) == 1 else { throw FinderIconError.unsupported }
        return info
    }

    private func defaultItem(_ url: URL) throws -> StudioFinderItemInfo {
        let item = try readItem(url)
        guard item.hasCustomIcon == 0, item.hasIconData == 0 else { throw FinderIconError.custom }
        return item
    }

    private func withAccess<T>(_ url: URL, _ operation: () throws -> T) throws -> T {
        guard url.startAccessingSecurityScopedResource() else { throw FinderIconError.access }
        defer { url.stopAccessingSecurityScopedResource() }
        return try operation()
    }

    private func nativeIcon(_ image: CGImage) -> NSImage {
        NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }

    private func appearance(at url: URL) throws -> String {
        let icon = workspace.icon(forFile: url.path)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { throw FinderIconError.unverified }
        var fingerprint = SHA256()
        for size in [16, 32, 128, 512] {
            guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                          bytesPerRow: size * 4, space: colorSpace,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { throw FinderIconError.unverified }
            var rect = CGRect(x: 0, y: 0, width: size, height: size)
            let graphics = NSGraphicsContext(cgContext: context, flipped: false)
            guard let image = icon.cgImage(forProposedRect: &rect, context: graphics, hints: nil),
                  let pixels = context.data else { throw FinderIconError.unverified }
            context.clear(rect)
            context.draw(image, in: rect)
            fingerprint.update(data: Data(bytes: pixels, count: size * size * 4))
        }
        return fingerprint.finalize().description
    }

    private func recordURL(_ id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString).appendingPathExtension("plist")
    }

    private func read(_ id: UUID) throws -> FinderIconChange {
        try PropertyListDecoder().decode(FinderIconChange.self, from: Data(contentsOf: recordURL(id)))
    }

    private func write(_ record: FinderIconChange) throws {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try PropertyListEncoder().encode(record)
        try data.write(to: recordURL(record.id), options: .atomic)
    }

    private func finish(_ record: inout FinderIconChange, as status: FinderIconChange.Status) throws {
        record.status = status
        record.bookmark = nil
        try write(record)
    }
}
