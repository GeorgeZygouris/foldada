import AppKit
// Cuts the icon sheet into 512-pixel PNG files. Usage: slice.swift sheet.png names.txt OUT_DIR
let a = CommandLine.arguments
let sheet = NSBitmapImageRep(data: try Data(contentsOf: URL(fileURLWithPath: a[1])))!.cgImage!
precondition(sheet.width == 4096 && sheet.height == 6656)
for (n, name) in try String(contentsOfFile: a[2], encoding: .utf8).split(separator: "\n").enumerated() {
    let c = CGContext(data: nil, width: 512, height: 512, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(sheet.cropping(to: CGRect(x: n % 8 * 512, y: n / 8 * 512, width: 512, height: 512))!, in: CGRect(x: 0, y: 0, width: 512, height: 512))
    let url = URL(fileURLWithPath: a[3]).appendingPathComponent(name + ".png")
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: url)
}
