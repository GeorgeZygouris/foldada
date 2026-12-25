import CoreImage
import Foundation
import VideoToolbox

enum ImageEnhancerError: LocalizedError {
    case unavailable
    case failed

    var errorDescription: String? {
        switch self {
        case .unavailable: String(localized: "macOS could not get the image model. Check your internet connection and try again.")
        case .failed: String(localized: "The resolution could not be enhanced.")
        }
    }
}

/// Enlarges small images four times with the super-resolution model included with macOS.
enum ImageEnhancer {
    private static let factor = 4

    /// False when this Mac lacks the feature or the image exceeds the model's input size.
    static func supports(_ image: CGImage) -> Bool {
        configuration(for: image) != nil
    }

    static func needsModel(for image: CGImage) -> Bool {
        configuration(for: image)?.configurationModelStatus != .ready
    }

    static func downloadModel(for image: CGImage) async throws {
        guard let configuration = configuration(for: image) else { throw ImageEnhancerError.unavailable }
        await withCheckedContinuation { continuation in
            configuration.downloadConfigurationModel { _ in continuation.resume() }
        }
        // macOS can report an error although the model is installed, so its status decides.
        guard !needsModel(for: image) else { throw ImageEnhancerError.unavailable }
    }

    static func enhance(_ image: CGImage) async throws -> CGImage {
        guard let configuration = configuration(for: image),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let flattened = flatten(image, colorSpace: colorSpace)
        else { throw ImageEnhancerError.failed }
        let context = CIContext(options: [.workingFormat: CIFormat.RGBAh])
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let input = try pixelBuffer(
            width: image.width, height: image.height, attributes: configuration.sourcePixelBufferAttributes
        )
        let output = try pixelBuffer(
            width: image.width * factor, height: image.height * factor,
            attributes: configuration.destinationPixelBufferAttributes
        )
        context.render(CIImage(cgImage: flattened), to: input, bounds: bounds, colorSpace: colorSpace)

        guard let source = VTFrameProcessorFrame(buffer: input, presentationTimeStamp: .zero),
              let destination = VTFrameProcessorFrame(buffer: output, presentationTimeStamp: .zero),
              let parameters = VTSuperResolutionScalerParameters(
                  sourceFrame: source, previousFrame: nil, previousOutputFrame: nil, opticalFlow: nil,
                  submissionMode: .random, destinationFrame: destination
              )
        else { throw ImageEnhancerError.failed }
        let processor = VTFrameProcessor()
        try processor.startSession(configuration: configuration)
        defer { processor.endSession() }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            processor.process(parameters: parameters) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }

        let enlarged = CIImage(cvPixelBuffer: output, options: [.colorSpace: colorSpace])
        guard let result = context.createCGImage(enlarged, from: enlarged.extent, format: .RGBA8, colorSpace: colorSpace)
        else { throw ImageEnhancerError.failed }
        return result
    }

    /// Puts transparent areas on black exactly as the wallpaper renderer does.
    private static func flatten(_ image: CGImage, colorSpace: CGColorSpace) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(bounds)
        context.draw(image, in: bounds)
        return context.makeImage()
    }

    private static func configuration(for image: CGImage) -> VTSuperResolutionScalerConfiguration? {
        guard VTSuperResolutionScalerConfiguration.isSupported else { return nil }
        return VTSuperResolutionScalerConfiguration(
            frameWidth: image.width, frameHeight: image.height, scaleFactor: factor, inputType: .image,
            usePrecomputedFlow: false, qualityPrioritization: .normal,
            revision: VTSuperResolutionScalerConfiguration.defaultRevision
        )
    }

    private static func pixelBuffer(width: Int, height: Int, attributes: [String: Any]) throws -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_64RGBAHalf, attributes as CFDictionary, &buffer)
        guard let buffer else { throw ImageEnhancerError.failed }
        return buffer
    }
}
