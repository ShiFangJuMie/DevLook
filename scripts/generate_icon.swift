#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconsetDir = root.appendingPathComponent("App/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

struct IconSpec {
    let points: Int
    let scale: Int
    var pixels: Int { points * scale }
    var filename: String {
        scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
    }
}

let specs: [IconSpec] = [
    .init(points: 16, scale: 1),
    .init(points: 16, scale: 2),
    .init(points: 32, scale: 1),
    .init(points: 32, scale: 2),
    .init(points: 128, scale: 1),
    .init(points: 128, scale: 2),
    .init(points: 256, scale: 1),
    .init(points: 256, scale: 2),
    .init(points: 512, scale: 1),
    .init(points: 512, scale: 2),
]

func renderIcon(pixels: Int) -> Data? {
    let size = CGFloat(pixels)
    let colorSpace = CGColorSpace(name: CGColorSpace.displayP3) ?? CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)

    let inset = size * 0.08
    let cardRect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let corner = cardRect.width * 0.225
    let cardPath = CGPath(roundedRect: cardRect, cornerWidth: corner, cornerHeight: corner, transform: nil)

    // Deep slate gradient background
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()
    let bgColors = [
        CGColor(colorSpace: colorSpace, components: [0.09, 0.12, 0.17, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.14, 0.19, 0.27, 1.0])!,
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: cardRect.midX, y: cardRect.minY),
            end: CGPoint(x: cardRect.midX, y: cardRect.maxY),
            options: []
        )
    }

    // Subtle inner top highlight border
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.15])!)
    ctx.setLineWidth(max(1.0, size * 0.015))
    ctx.addPath(cardPath)
    ctx.strokePath()
    ctx.restoreGState()

    // Window header dots (traffic lights hint) for sizes >= 64
    if pixels >= 64 {
        let dotR = size * 0.022
        let dotY = cardRect.maxY - size * 0.11
        let dotColors: [[CGFloat]] = [
            [0.98, 0.38, 0.35, 0.92],
            [0.98, 0.74, 0.22, 0.92],
            [0.24, 0.80, 0.44, 0.92],
        ]
        for (idx, comp) in dotColors.enumerated() {
            let cx = cardRect.minX + size * 0.12 + CGFloat(idx) * (dotR * 3.1)
            ctx.setFillColor(CGColor(colorSpace: colorSpace, components: comp)!)
            ctx.fillEllipse(in: CGRect(x: cx - dotR, y: dotY - dotR, width: dotR * 2, height: dotR * 2))
        }
    }

    // Crisp geometric code chevron `<` and QuickLook magnifying lens
    let strokeW = max(1.6, size * 0.058)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Left code bracket `<`
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.35, 0.77, 0.99, 1.0])!)
    ctx.setLineWidth(strokeW)
    let cy = cardRect.midY - size * 0.02
    let leftX = cardRect.minX + cardRect.width * 0.22
    let armDX = cardRect.width * 0.13
    let armDY = cardRect.height * 0.14
    ctx.move(to: CGPoint(x: leftX + armDX, y: cy + armDY))
    ctx.addLine(to: CGPoint(x: leftX, y: cy))
    ctx.addLine(to: CGPoint(x: leftX + armDX, y: cy - armDY))
    ctx.strokePath()

    // Center slash `/`
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.58, 0.88, 0.65, 0.95])!)
    ctx.move(to: CGPoint(x: cardRect.midX - size * 0.04, y: cy - armDY * 1.08))
    ctx.addLine(to: CGPoint(x: cardRect.midX + size * 0.03, y: cy + armDY * 1.08))
    ctx.strokePath()

    // QuickLook inspection lens on right
    let lensR = cardRect.width * 0.135
    let lensCenter = CGPoint(x: cardRect.minX + cardRect.width * 0.67, y: cy + size * 0.015)
    ctx.setFillColor(CGColor(colorSpace: colorSpace, components: [0.35, 0.77, 0.99, 0.14])!)
    ctx.fillEllipse(in: CGRect(x: lensCenter.x - lensR, y: lensCenter.y - lensR, width: lensR * 2, height: lensR * 2))

    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.96, 0.98, 1.0, 0.96])!)
    ctx.setLineWidth(strokeW * 0.92)
    ctx.strokeEllipse(in: CGRect(x: lensCenter.x - lensR, y: lensCenter.y - lensR, width: lensR * 2, height: lensR * 2))

    let angle = -CGFloat.pi / 4.0
    let handleStart = CGPoint(
        x: lensCenter.x + cos(angle) * lensR,
        y: lensCenter.y + sin(angle) * lensR
    )
    let handleEnd = CGPoint(
        x: lensCenter.x + cos(angle) * (lensR * 1.78),
        y: lensCenter.y + sin(angle) * (lensR * 1.78)
    )
    ctx.move(to: handleStart)
    ctx.addLine(to: handleEnd)
    ctx.strokePath()

    guard let cgImage = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: .png, properties: [:])
}

var imagesJSON: [[String: String]] = []
for spec in specs {
    guard let png = renderIcon(pixels: spec.pixels) else {
        fatalError("Failed to render icon \(spec.filename)")
    }
    try png.write(to: iconsetDir.appendingPathComponent(spec.filename))
    imagesJSON.append([
        "filename": spec.filename,
        "idiom": "mac",
        "scale": "\(spec.scale)x",
        "size": "\(spec.points)x\(spec.points)",
    ])
}

let contents: [String: Any] = [
    "images": imagesJSON,
    "info": ["author": "xcode", "version": 1],
]
let jsonData = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try jsonData.write(to: iconsetDir.appendingPathComponent("Contents.json"))
print("Generated \(specs.count) AppIcon PNGs.")
