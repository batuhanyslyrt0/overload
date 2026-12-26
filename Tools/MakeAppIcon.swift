// Draws Overload's app icons (light, dark, tinted) as 1024×1024 PNGs.
// Run from the project folder:  swift Tools/MakeAppIcon.swift
//
// Design: the sleeve of a bar loaded with competition plates, seen from the side,
// each plate taller than the one before (progressive overload).
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size: CGFloat = 1024
let outputFolder = URL(fileURLWithPath: "Overload/Assets.xcassets/AppIcon.appiconset", isDirectory: true)

struct Palette { var floor: CGColor; var bar: CGColor; var plates: [CGColor] }

func rgb(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func drawIcon(_ p: Palette, to url: URL) throws {
    guard let c = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw CocoaError(.featureUnsupported) }
    c.setFillColor(p.floor)
    c.fill(CGRect(x: 0, y: 0, width: size, height: size))
    func block(_ x: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat, _ color: CGColor) {
        c.setFillColor(color)
        c.addPath(CGPath(roundedRect: CGRect(x: x, y: (size - height) / 2, width: width, height: height),
                         cornerWidth: radius, cornerHeight: radius, transform: nil))
        c.fillPath()
    }
    block(-40, 1104, 64, 0, p.bar)
    let heights: [CGFloat] = [300, 450, 600, 750]
    for (index, height) in heights.enumerated() {
        block(170 + CGFloat(index) * 176, 156, height, 30, p.plates[index])
    }
    guard let image = c.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
}

let light = Palette(floor: rgb(0xE8EAEC), bar: rgb(0x7D848A), plates: [0x0B7A3B, 0xFFC61A, 0x0A4DAD, 0xC8102E].map(rgb))
let dark = Palette(floor: rgb(0x17181A), bar: rgb(0x767C82), plates: [0x1F9D55, 0xFFC61A, 0x2F74DB, 0xE0313F].map(rgb))
// Tinted icons are drawn in greyscale; iOS applies the person's tint colour.
let tinted = Palette(floor: rgb(0x000000), bar: rgb(0x5A5A5A), plates: [0x8C8C8C, 0xB2B2B2, 0xD8D8D8, 0xFFFFFF].map(rgb))

try FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
try drawIcon(light, to: outputFolder.appendingPathComponent("AppIcon.png"))
try drawIcon(dark, to: outputFolder.appendingPathComponent("AppIcon-Dark.png"))
try drawIcon(tinted, to: outputFolder.appendingPathComponent("AppIcon-Tinted.png"))

let contents = """
{
  "images" : [
    { "filename" : "AppIcon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ],
      "filename" : "AppIcon-Dark.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "tinted" } ],
      "filename" : "AppIcon-Tinted.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""
try contents.write(to: outputFolder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
print("Icons written to \(outputFolder.path)")
