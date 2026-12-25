import CoreGraphics
import Foundation
import UniformTypeIdentifiers

enum StudioDesign: String, Codable, Hashable, Sendable {
    case icon
    case wallpaper

    var title: String { self == .icon ? String(localized: "Icon Editor") : String(localized: "Wallpaper Studio") }
    var importDimension: Int { self == .icon ? 2048 : 7680 }
    var zoomRange: ClosedRange<Double> { self == .icon ? 0.25...2 : 1...3 }
}

struct StudioTheme: Codable, Sendable {
    struct WallpaperSettings: Codable, Sendable {
        let dimensions: PixelDimensions
        let coverNotch: Bool
        let notchCoverage: Double
        /// Missing in themes saved before the option existed.
        var enhanceResolution: Bool?
    }

    struct Settings: Codable, Sendable {
        let design: StudioDesign
        let placement: ImagePlacement
        let wallpaper: WallpaperSettings?

        func validate(for image: CGImage) throws {
            guard design.zoomRange.contains(placement.scale),
                  (-0.5...0.5).contains(placement.horizontal),
                  (-0.5...0.5).contains(placement.vertical)
            else { throw StudioThemeError.invalidSettings }

            switch (design, wallpaper) {
            case (.icon, nil):
                break
            case (.wallpaper, let settings?):
                guard settings.dimensions.isValidWallpaper,
                      StudioCanvas.notchCoverageRange.contains(settings.notchCoverage)
                else { throw StudioThemeError.invalidSettings }
                if settings.coverNotch, StudioCanvas.wallpaperWithNotch(
                    source: image, width: settings.dimensions.width, coverage: settings.notchCoverage
                ) == nil {
                    throw StudioThemeError.invalidSettings
                }
            default:
                throw StudioThemeError.invalidSettings
            }
        }
    }

    static let fileExtension = "foldadatheme"
    static let contentType = UTType(exportedAs: "io.github.dadaist-foldada.foldada.theme", conformingTo: .data)
    private static let currentVersion = 1
    private static let maximumFileBytes = 96_000_000

    let version: Int
    let settings: Settings
    let imagePNG: Data

    static func encode(image: CGImage, settings: Settings) throws -> Data {
        try settings.validate(for: image)
        let png = try StudioImageRenderer.encode(image, as: .png)
        guard png.count < maximumFileBytes else { throw StudioThemeError.tooLarge }
        let theme = StudioTheme(version: currentVersion, settings: settings, imagePNG: png)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try encoder.encode(theme)
        guard data.count <= maximumFileBytes else { throw StudioThemeError.tooLarge }
        return data
    }

    static func load(from url: URL) throws -> (CGImage, Settings) {
        let data = try StudioImageRenderer.readFile(
            from: url, byteLimit: maximumFileBytes,
            invalidFile: StudioThemeError.invalidFile, oversizedFile: StudioThemeError.tooLarge
        )
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> (CGImage, Settings) {
        guard data.count <= maximumFileBytes else { throw StudioThemeError.tooLarge }
        guard data.starts(with: "bplist00".utf8),
              let theme = try? PropertyListDecoder().decode(Self.self, from: data)
        else { throw StudioThemeError.invalidFile }
        guard theme.version == currentVersion else { throw StudioThemeError.unsupportedVersion(theme.version) }

        let image: CGImage
        do {
            image = try StudioImageRenderer.decode(
                theme.imagePNG, maxDimension: theme.settings.design.importDimension, requiredType: .png
            )
        } catch {
            throw StudioThemeError.invalidImage
        }
        try theme.settings.validate(for: image)
        return (image, theme.settings)
    }
}

enum StudioThemeError: LocalizedError {
    case invalidFile
    case tooLarge
    case unsupportedVersion(Int)
    case invalidImage
    case invalidSettings

    var errorDescription: String? {
        switch self {
        case .invalidFile: String(localized: "This file is not a readable Foldada theme.")
        case .tooLarge: String(localized: "Foldada themes must be 96 MB or smaller.")
        case .unsupportedVersion(let version): String(localized: "Theme version \(version) is unsupported by this build.")
        case .invalidImage: String(localized: "The theme does not contain a supported PNG image.")
        case .invalidSettings: String(localized: "The theme contains invalid design settings.")
        }
    }
}
