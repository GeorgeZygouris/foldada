import AppKit
import Observation
import UniformTypeIdentifiers

struct WallpaperState {
    let url: URL
    var options: [NSWorkspace.DesktopImageOptionKey: Any] = [:]
}

/// The desktop a change applies to: one display in its current Space.
@MainActor
struct WallpaperDesktop {
    var read: () -> WallpaperState?
    var write: (WallpaperState) throws -> Void

    static func on(_ screen: NSScreen) -> WallpaperDesktop {
        let workspace = NSWorkspace.shared
        return WallpaperDesktop {
            guard let url = workspace.desktopImageURL(for: screen) else { return nil }
            return WallpaperState(url: url, options: workspace.desktopImageOptions(for: screen) ?? [:])
        } write: {
            try workspace.setDesktopImageURL($0.url, for: screen, options: $0.options)
        }
    }

    static var current: WallpaperDesktop? { NSScreen.main.map(on) }
}

enum WallpaperError: LocalizedError {
    case unavailable
    case notApplied
    case previousMissing

    var errorDescription: String? {
        switch self {
        case .unavailable: String(localized: "Foldada could not read the current wallpaper.")
        case .notApplied: String(localized: "macOS did not apply the wallpaper.")
        case .previousMissing: String(localized: "The previous wallpaper file was moved or deleted. Choose a wallpaper in System Settings.")
        }
    }
}

/// Sets wallpapers and keeps what is needed to return to the one each replaced.
///
/// An applied image and its record share a name, so the wallpaper on screen identifies its own record.
/// This keeps every display and Space independent and leaves later changes made elsewhere alone.
@MainActor
@Observable
final class WallpaperChanges {
    private struct Record: Codable {
        let date: Date
        let previous: URL
        let scaling: UInt?
        let allowsClipping: Bool?
        let fillColor: Data?
    }

    static let shared = WallpaperChanges(directory: URL.applicationSupportDirectory
        .appendingPathComponent("Foldada", isDirectory: true)
        .appendingPathComponent("Wallpapers", isDirectory: true))

    /// Grows with every change, so each view that offers to restore stays current.
    private(set) var revision = 0

    private let directory: URL
    private let files = FileManager.default

    init(directory: URL) {
        self.directory = directory
    }

    /// Whether the wallpaper on screen is a file Foldada can return to later.
    func canReturnToCurrent(on desktop: WallpaperDesktop) -> Bool {
        guard let url = desktop.read()?.url, isImageFile(url) else { return false }
        // System defaults can stand in for dynamic wallpapers that public APIs do not describe.
        return !url.standardizedFileURL.path.hasPrefix("/System/Library/CoreServices/")
    }

    func canRestore(on desktop: WallpaperDesktop) -> Bool {
        guard let url = desktop.read()?.url else { return false }
        return record(for: url) != nil
    }

    func apply(_ png: Data, on desktop: WallpaperDesktop) async throws {
        guard let previous = desktop.read() else { throw WallpaperError.unavailable }
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        // macOS keeps showing the old image when a file is replaced, so each wallpaper gets a new name.
        let image = directory.appendingPathComponent(UUID().uuidString).appendingPathExtension("png")
        let record = Record(
            date: Date(), previous: previous.url,
            scaling: (previous.options[.imageScaling] as? NSNumber)?.uintValue,
            allowsClipping: (previous.options[.allowClipping] as? NSNumber)?.boolValue,
            fillColor: try (previous.options[.fillColor] as? NSColor).map {
                try NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true)
            }
        )
        do {
            try png.write(to: image, options: .atomic)
            try PropertyListEncoder().encode(record).write(to: recordURL(for: image), options: .atomic)
            try await set(WallpaperState(url: image, options: [
                .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue, .allowClipping: true
            ]), on: desktop)
        } catch {
            // Keep the files if macOS shows the image after all.
            if let current = desktop.read()?.url, !isSame(current, image) {
                try? files.removeItem(at: image)
                try? files.removeItem(at: recordURL(for: image))
            }
            throw error
        }
    }

    func restore(on desktop: WallpaperDesktop) async throws {
        guard let current = desktop.read()?.url, let record = record(for: current) else { throw WallpaperError.unavailable }
        guard isImageFile(record.previous) else { throw WallpaperError.previousMissing }
        var options: [NSWorkspace.DesktopImageOptionKey: Any] = [:]
        options[.imageScaling] = record.scaling
        options[.allowClipping] = record.allowsClipping
        options[.fillColor] = try record.fillColor.flatMap {
            try NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: $0)
        }
        try await set(WallpaperState(url: record.previous, options: options), on: desktop)
    }

    private func set(_ state: WallpaperState, on desktop: WallpaperDesktop) async throws {
        try desktop.write(state)
        for _ in 0..<20 {
            if let current = desktop.read()?.url, isSame(current, state.url) {
                revision += 1
                return
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw WallpaperError.notApplied
    }

    private func record(for image: URL) -> Record? {
        guard isSame(image.deletingLastPathComponent(), directory),
              let data = try? Data(contentsOf: recordURL(for: image)) else { return nil }
        return try? PropertyListDecoder().decode(Record.self, from: data)
    }

    private func recordURL(for image: URL) -> URL {
        image.deletingPathExtension().appendingPathExtension("plist")
    }

    // Works without permission to read the file itself.
    private func isImageFile(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        guard url.isFileURL, files.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue,
              let type = UTType(filenameExtension: url.pathExtension) else { return false }
        return type.conforms(to: .image)
    }

    private func isSame(_ first: URL, _ second: URL) -> Bool {
        first.resolvingSymlinksInPath().path == second.resolvingSymlinksInPath().path
    }
}
