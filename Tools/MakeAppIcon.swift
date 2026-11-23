// Draws Overload's app icons (light, dark, tinted) as 1024×1024 PNGs.
// Run from the project folder:  swift Tools/MakeAppIcon.swift
//
// Design ("Defter"): a notebook page with faint ruled lines and a red margin,
// an ink barbell across the middle and a red upward chevron above it
// (progressive overload: the weight goes up).
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size: CGFloat = 1024
let outputFolder = URL(fileURLWithPath: "Overload/Assets.xcassets/AppIcon.appiconset", isDirectory: true)

struct Palette {
    var paper: CGColor
    var rule: CGColor
    var margin: CGColor
    var ink: CGColor
    var accent: CGColor
}

func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func drawIcon(_ p: Palette, to url: URL) throws {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let c = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else { throw CocoaError(.featureUnsupported) }

    // Paper (opaque, as App Store icons must be)
    c.setFillColor(p.paper)
    c.fill(CGRect(x: 0, y: 0, width: size, height: size))

    // Ruled lines and the red margin of a notebook page
    c.setFillColor(p.rule)
    for i in 1...6 {
        c.fill(CGRect(x: 0, y: CGFloat(i) * 146 - 4, width: size, height: 8))
    }
    c.setFillColor(p.margin)
    c.fill(CGRect(x: 92, y: 0, width: 10, height: size))

    // Barbell, centred slightly below the middle
    let cy: CGFloat = 450
    c.setFillColor(p.ink)
    c.addPath(rounded(CGRect(x: 176, y: cy - 20, width: 672, height: 40), 20))      // bar
    c.fillPath()
    for side in [-1.0, 1.0] as [CGFloat] {
        let x0 = size / 2 + side * 205
        // inner big plate, outer smaller plate, collar
        let plates: [(dx: CGFloat, w: CGFloat, h: CGFloat)] = [(0, 64, 300), (side * 78, 50, 218), (side * 140, 24, 100)]
        for plate in plates {
            let x = x0 + plate.dx - plate.w / 2
            c.addPath(rounded(CGRect(x: x, y: cy - plate.h / 2, width: plate.w, height: plate.h), plate.w * 0.32))
            c.fillPath()
        }
    }

    // Red upward chevron above the bar
    c.setStrokeColor(p.accent)
    c.setLineWidth(58)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.move(to: CGPoint(x: size / 2 - 120, y: 700))
    c.addLine(to: CGPoint(x: size / 2, y: 820))
    c.addLine(to: CGPoint(x: size / 2 + 120, y: 700))
    c.strokePath()

    guard let image = c.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
}

let light = Palette(paper: rgb(0xF6F2EA), rule: rgb(0xE4DCCB), margin: rgb(0xE9B9B3),
                    ink: rgb(0x1F1D1A), accent: rgb(0xB3261E))
let dark = Palette(paper: rgb(0x1A1916), rule: rgb(0x2A2824), margin: rgb(0x4A2724),
                   ink: rgb(0xEEE9DE), accent: rgb(0xE36357))
// Tinted icons are drawn in greyscale; iOS applies the person's tint colour.
let tinted = Palette(paper: rgb(0x000000), rule: rgb(0x000000), margin: rgb(0x000000),
                     ink: rgb(0xFFFFFF), accent: rgb(0xB0B0B0))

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
