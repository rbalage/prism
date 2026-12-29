#!/usr/bin/env swift
// Draws the minimal Prism application icon (1024×1024) into the path given as
// the first argument (default Resources/AppIcon-1024.png).
//
// Design: a quiet dark squircle with a single gauge ring — muted track, one
// short mint progress arc and a small centre dot. One accent colour, two shapes.
import AppKit
import CoreGraphics

let size = 1024
guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
      let ctx = NSGraphicsContext(bitmapImageRep: rep)?.cgContext else { exit(1) }

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))
let space = CGColorSpaceCreateDeviceRGB()

// Quiet dark squircle on the macOS icon grid.
let body = CGRect(x: 92, y: 92, width: 840, height: 840)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 195, cornerHeight: 195, transform: nil)
ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()
let bg = CGGradient(colorsSpace: space,
                    colors: [color(0.125, 0.13, 0.155), color(0.055, 0.058, 0.07)] as CFArray,
                    locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 932), end: CGPoint(x: 512, y: 92), options: [])
// Very soft top sheen for depth; no colour blobs.
let sheen = CGGradient(colorsSpace: space,
                       colors: [color(1, 1, 1, 0.065), color(1, 1, 1, 0)] as CFArray,
                       locations: [0, 1])!
ctx.drawLinearGradient(sheen, start: CGPoint(x: 512, y: 932), end: CGPoint(x: 512, y: 520), options: [])
ctx.restoreGState()
ctx.addPath(bodyPath)
ctx.setStrokeColor(color(1, 1, 1, 0.09))
ctx.setLineWidth(4)
ctx.strokePath()

// Single gauge ring.
let center = CGPoint(x: 512, y: 512)
let radius: CGFloat = 210
let lineWidth: CGFloat = 46
let mint = color(0.49, 0.90, 0.78)

ctx.saveGState()
ctx.setLineWidth(lineWidth)
ctx.setStrokeColor(color(1, 1, 1, 0.10))
ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.strokePath()

let sweep: CGFloat = 0.30 * 2 * .pi
ctx.setLineCap(.round)
ctx.setLineWidth(lineWidth)
ctx.setStrokeColor(mint)
ctx.addArc(center: center, radius: radius, startAngle: .pi / 2, endAngle: .pi / 2 - sweep, clockwise: true)
ctx.strokePath()
ctx.restoreGState()

// One small neutral centre dot.
let dotR: CGFloat = 24
ctx.setFillColor(color(0.96, 0.97, 0.98))
ctx.fillEllipse(in: CGRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2))

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon-1024.png"
try! FileManager.default.createDirectory(atPath: (out as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
try! png.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
