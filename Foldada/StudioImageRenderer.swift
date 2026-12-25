import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum StudioImageFormat: String, CaseIterable, Sendable {
    case png
    case icns

    var type: UTType {
        self == .png ? .png : .icns
    }

    var label: String { rawValue.uppercased() }
}

struct ImagePlacement: Codable, Equatable, Sendable {
    var scale = 1.0
    var horizontal = 0.0
    var vertical = 0.0
}

/// The screen a wallpaper is prepared for.
struct StudioDisplay: Equatable, Sendable {
    let dimensions: PixelDimensions
    let notchHeight: Int

    /// Bar share that still covers the notch after macOS fills the screen and crops the overflow evenly.
    func notchCoverage(for image: PixelDimensions) -> Double? {
        guard notchHeight > 0 else { return nil }
        let screenHeight = Double(dimensions.height)
        let notch = Double(notchHeight)
        let imageHeight = Double(image.height) * Double(dimensions.width) / Double(image.width)
        let coverage: Double
        if imageHeight + notch > screenHeight {
            let bar = 2 * notch + imageHeight - screenHeight
            coverage = bar / (imageHeight + bar) * 100
        } else {
            coverage = notch / screenHeight * 100
        }
        return min((coverage * 10).rounded(.up) / 10, StudioCanvas.notchCoverageRange.upperBound)
    }
}

struct PixelDimensions: Codable, Equatable, Sendable {
    let width: Int
    let height: Int

    static let icon = PixelDimensions(width: 512, height: 512)

    var aspectRatio: CGFloat { CGFloat(width) / CGFloat(height) }

    var isValidWallpaper: Bool {
        (16...7680).contains(width) && (16...7680).contains(height) && width * height <= 40_000_000
    }

    var previewSize: PixelDimensions {
        let scale = min(1, 768.0 / Double(max(width, height)))
        return PixelDimensions(
            width: max(1, Int((Double(width) * scale).rounded())),
            height: max(1, Int((Double(height) * scale).rounded()))
        )
    }
}

enum StudioCanvas: Sendable {
    case icon
    case wallpaper(dimensions: PixelDimensions)
    case wallpaperWithNotch(dimensions: PixelDimensions, imageHeight: Int)

    static let notchCoverageRange = 0.0...15.0

    static func wallpaperWithNotch(source: CGImage, width: Int, coverage: Double) -> StudioCanvas? {
        guard (16...7680).contains(width), notchCoverageRange.contains(coverage) else { return nil }
        let scaledHeight = Double(source.height) * Double(width) / Double(source.width)
        let imageHeight = max(1, Int(scaledHeight.rounded()))
        let outputHeight = Int((Double(imageHeight) / (1 - coverage / 100)).rounded())
        let dimensions = PixelDimensions(width: width, height: outputHeight)
        guard dimensions.isValidWallpaper else { return nil }
        return .wallpaperWithNotch(dimensions: dimensions, imageHeight: imageHeight)
    }

    var dimensions: PixelDimensions {
        switch self {
        case .icon: .icon
        case .wallpaper(let dimensions), .wallpaperWithNotch(let dimensions, _): dimensions
        }
    }
}

enum StudioImageError: LocalizedError {
    case invalidImage
    case inputTooLarge
    case invalidDimensions
    case renderFailed
    case exportFailed
    case sourceOverwrite

    var errorDescription: String? {
        switch self {
        case .invalidImage: String(localized: "Choose a readable image file.")
        case .inputTooLarge: String(localized: "Choose an image under 32 MB and 64 megapixels.")
        case .invalidDimensions: String(localized: "Enter dimensions from 16 to 7,680 pixels, up to 40 megapixels.")
        case .renderFailed: String(localized: "The image could not be rendered.")
        case .exportFailed: String(localized: "The image could not be encoded in the selected format.")
        case .sourceOverwrite: String(localized: "Choose a different destination to keep the original image intact.")
        }
    }
}

enum StudioImageRenderer {
    private static let maximumInputBytes = 32_000_000
    private static let maximumInputPixels = 64_000_000

    static func load(from url: URL, maxDimension: Int) throws -> CGImage {
        let data = try readFile(
            from: url, byteLimit: maximumInputBytes,
            invalidFile: StudioImageError.invalidImage, oversizedFile: StudioImageError.inputTooLarge
        )
        return try decode(data, maxDimension: maxDimension)
    }

    /// Returns a small copy together with the upright size of the original.
    static func thumbnail(from url: URL, maxDimension: Int) throws -> (image: CGImage, dimensions: PixelDimensions) {
        let data = try readFile(
            from: url, byteLimit: maximumInputBytes,
            invalidFile: StudioImageError.invalidImage, oversizedFile: StudioImageError.inputTooLarge
        )
        let image = try decode(data, maxDimension: maxDimension)
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { throw StudioImageError.invalidImage }
        // EXIF orientations 5 through 8 turn the image by a quarter.
        let turned = (properties[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
        return (image, PixelDimensions(width: turned ? height : width, height: turned ? width : height))
    }

    /// Renders an image file as an icon with the default placement.
    static func icon(from url: URL) throws -> CGImage {
        try render(
            load(from: url, maxDimension: StudioDesign.icon.importDimension), placement: ImagePlacement(), canvas: .icon
        )
    }

    static func readFile(
        from url: URL, byteLimit: Int, invalidFile: any Error, oversizedFile: any Error
    ) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true else { throw invalidFile }
        if let fileSize = values.fileSize, fileSize > byteLimit {
            throw oversizedFile
        }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }

        var bytes = Data()
        while let chunk = try file.read(upToCount: 256 * 1024), !chunk.isEmpty {
            guard chunk.count <= byteLimit - bytes.count else { throw oversizedFile }
            bytes.append(chunk)
        }

        return bytes
    }

    static func decode(_ data: Data, maxDimension: Int, requiredType: UTType? = nil) throws -> CGImage {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0
        else { throw StudioImageError.invalidImage }
        guard width <= maximumInputPixels / height else { throw StudioImageError.inputTooLarge }
        if let requiredType, (CGImageSourceGetType(source) as String?) != requiredType.identifier {
            throw StudioImageError.invalidImage
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw StudioImageError.invalidImage }
        return image
    }

    static func render(
        _ image: CGImage,
        placement: ImagePlacement,
        canvas: StudioCanvas,
        preview: Bool = false
    ) throws -> CGImage {
        let dimensions = canvas.dimensions
        guard dimensions.isValidWallpaper else { throw StudioImageError.invalidDimensions }
        let raster = preview ? dimensions.previewSize : dimensions
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: raster.width, height: raster.height, bitsPerComponent: 8,
                  bytesPerRow: raster.width * 4, space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { throw StudioImageError.renderFailed }
        // Use the export's coordinate space so the preview and full-size crop match.
        let width = CGFloat(dimensions.width)
        let height = CGFloat(dimensions.height)
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        context.scaleBy(x: CGFloat(raster.width) / width, y: CGFloat(raster.height) / height)
        context.interpolationQuality = .high

        let imageSize = scaledSize(of: image, scale: placement.scale, canvas: canvas)
        let imageWidth = imageSize.width
        let imageHeight = imageSize.height
        let drawRect: CGRect
        switch canvas {
        case .icon:
            context.clear(bounds)
            drawRect = CGRect(
                x: (width - imageWidth) / 2 + width * placement.horizontal,
                y: (height - imageHeight) / 2 - height * placement.vertical,
                width: imageWidth, height: imageHeight
            )
        case .wallpaper:
            context.setFillColor(gray: 0, alpha: 1)
            context.fill(bounds)
            drawRect = CGRect(
                x: (imageWidth - width) * (placement.horizontal - 0.5),
                y: (imageHeight - height) * (-placement.vertical - 0.5),
                width: imageWidth, height: imageHeight
            )
        case .wallpaperWithNotch:
            context.setFillColor(gray: 0, alpha: 1)
            context.fill(bounds)
            drawRect = CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight)
        }
        context.draw(image, in: drawRect)

        guard let result = context.makeImage() else { throw StudioImageError.renderFailed }
        return result
    }

    /// Moves the image with the pointer. `translation` is a fraction of the canvas, with positive y pointing down.
    static func move(
        _ placement: ImagePlacement, by translation: CGSize, image: CGImage, canvas: StudioCanvas
    ) -> ImagePlacement {
        let travel: CGSize
        switch canvas {
        case .icon:
            travel = CGSize(width: 1, height: 1)
        case .wallpaper(let dimensions):
            let size = scaledSize(of: image, scale: placement.scale, canvas: canvas)
            travel = CGSize(
                width: size.width / CGFloat(dimensions.width) - 1,
                height: size.height / CGFloat(dimensions.height) - 1
            )
        case .wallpaperWithNotch:
            return placement
        }
        func moved(_ position: Double, _ distance: CGFloat, _ range: CGFloat) -> Double {
            range > 0.0001 ? min(0.5, max(-0.5, position + distance / range)) : position
        }
        var result = placement
        result.horizontal = moved(placement.horizontal, translation.width, travel.width)
        result.vertical = moved(placement.vertical, translation.height, travel.height)
        return result
    }

    private static func scaledSize(of image: CGImage, scale: Double, canvas: StudioCanvas) -> CGSize {
        let width = CGFloat(canvas.dimensions.width)
        let height = CGFloat(canvas.dimensions.height)
        let xFit = width / CGFloat(image.width)
        let yFit = height / CGFloat(image.height)
        switch canvas {
        case .icon:
            let factor = min(xFit, yFit) * scale
            return CGSize(width: CGFloat(image.width) * factor, height: CGFloat(image.height) * factor)
        case .wallpaper:
            let factor = max(xFit, yFit) * scale
            return CGSize(
                width: max(width, CGFloat(image.width) * factor),
                height: max(height, CGFloat(image.height) * factor)
            )
        case .wallpaperWithNotch(_, let imageHeight):
            return CGSize(width: width, height: CGFloat(imageHeight))
        }
    }

    static func encode(_ image: CGImage, as format: StudioImageFormat) throws -> Data {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data, format.type.identifier as CFString, 1, nil
        ) else { throw StudioImageError.exportFailed }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw StudioImageError.exportFailed }
        return data as Data
    }

    static func save(_ data: Data, to destination: URL, protecting source: URL) throws {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }

        let original = source.resolvingSymlinksInPath().standardizedFileURL
        let output = destination.resolvingSymlinksInPath().standardizedFileURL
        guard original.path != output.path else { throw StudioImageError.sourceOverwrite }
        let keys: Set<URLResourceKey> = [.fileResourceIdentifierKey]
        if let originalID = (try? original.resourceValues(forKeys: keys))?.fileResourceIdentifier,
           let outputID = (try? output.resourceValues(forKeys: keys))?.fileResourceIdentifier,
           originalID.isEqual(outputID) {
            throw StudioImageError.sourceOverwrite
        }
        try data.write(to: destination, options: .atomic)
    }
}
