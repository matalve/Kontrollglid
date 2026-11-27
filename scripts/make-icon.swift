#!/usr/bin/env swift
// Draws the Kontrollglid app icon and writes every size into the asset catalog.
// Run from the repository root: swift scripts/make-icon.swift
//
// Motif: the ⌃ (Control) caret gliding forward on three speed lines,
// "control" + "glide", on a dusk-blue macOS squircle.
import AppKit

let outDir = "Kontrollglid/Assets.xcassets/AppIcon.appiconset"

func render(size px: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let s = CGFloat(px) / 1024
    ctx.scaleBy(x: s, y: s)

    // macOS icon grid: 824 pt body centred on a 1024 canvas.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: body, cornerWidth: 186, cornerHeight: 186, transform: nil)

    // Drop shadow under the body.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28,
                  color: NSColor.black.withAlphaComponent(0.35).cgColor)
    ctx.addPath(shape)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // Background gradient: deep indigo at the bottom left to teal at the top right.
    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    let cs = CGColorSpaceCreateDeviceRGB()
    let bg = CGGradient(colorsSpace: cs, colors: [
        NSColor(srgbRed: 0.13, green: 0.11, blue: 0.38, alpha: 1).cgColor,
        NSColor(srgbRed: 0.20, green: 0.32, blue: 0.78, alpha: 1).cgColor,
        NSColor(srgbRed: 0.18, green: 0.78, blue: 0.82, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 100, y: 100), end: CGPoint(x: 924, y: 924), options: [])

    // Soft highlight in the upper half.
    let glow = CGGradient(colorsSpace: cs, colors: [
        NSColor.white.withAlphaComponent(0.22).cgColor,
        NSColor.white.withAlphaComponent(0).cgColor,
    ] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 600, y: 860), startRadius: 0,
                           endCenter: CGPoint(x: 600, y: 860), endRadius: 560, options: [])

    // Speed lines: three tapering strokes trailing to the left.
    // Each line stops a fixed gap before the caret's left leg, so they follow its slant.
    let legX = { (y: CGFloat) in 420 + (y - 400) * 200 / 290 }
    let lines: [(y: CGFloat, x0: CGFloat, x1: CGFloat, w: CGFloat)] = [480, 570, 660].map { y in
        let end = legX(y) - 70
        return (y, end - 250, end, 30)
    }
    for l in lines {
        let fade = CGGradient(colorsSpace: cs, colors: [
            NSColor.white.withAlphaComponent(0).cgColor,
            NSColor.white.withAlphaComponent(0.85).cgColor,
        ] as CFArray, locations: [0, 1])!
        ctx.saveGState()
        let r = CGRect(x: l.x0, y: l.y - l.w / 2, width: l.x1 - l.x0, height: l.w)
        ctx.addPath(CGPath(roundedRect: r, cornerWidth: l.w / 2, cornerHeight: l.w / 2, transform: nil))
        ctx.clip()
        ctx.drawLinearGradient(fade, start: CGPoint(x: l.x0, y: l.y), end: CGPoint(x: l.x1, y: l.y), options: [])
        ctx.restoreGState()
    }

    // The ⌃ caret.
    ctx.saveGState()
    let caret = CGMutablePath()
    caret.move(to: CGPoint(x: 420, y: 400))
    caret.addLine(to: CGPoint(x: 620, y: 690))
    caret.addLine(to: CGPoint(x: 820, y: 400))
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24,
                  color: NSColor(srgbRed: 0.05, green: 0.04, blue: 0.2, alpha: 0.45).cgColor)
    ctx.addPath(caret)
    ctx.setLineWidth(96)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setStrokeColor(NSColor.white.cgColor)
    ctx.strokePath()
    ctx.restoreGState()

    ctx.restoreGState() // body clip

    // Thin inner edge for definition on light backgrounds.
    ctx.addPath(CGPath(roundedRect: body.insetBy(dx: 1.5, dy: 1.5), cornerWidth: 185, cornerHeight: 185, transform: nil))
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.18).cgColor)
    ctx.setLineWidth(3)
    ctx.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
try fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

var images: [String] = []
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = pt * scale
        let name = "icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"
        try render(size: px).write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
        images.append("""
            { "idiom" : "mac", "size" : "\(pt)x\(pt)", "scale" : "\(scale)x", "filename" : "\(name)" }
        """)
    }
}
let contents = "{\n  \"images\" : [\n" + images.joined(separator: ",\n") +
    "\n  ],\n  \"info\" : { \"author\" : \"xcode\", \"version\" : 1 }\n}\n"
try contents.write(toFile: "\(outDir)/Contents.json", atomically: true, encoding: .utf8)
try #"{ "info" : { "author" : "xcode", "version" : 1 } }"#.write(
    toFile: "Kontrollglid/Assets.xcassets/Contents.json", atomically: true, encoding: .utf8)
print("Wrote \(images.count) icon images to \(outDir)")
