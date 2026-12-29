import AppKit
import CoreGraphics

let W: CGFloat = 1200, H: CGFloat = 630
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
let ctx = NSGraphicsContext.current!.cgContext
let space = CGColorSpaceCreateDeviceRGB()

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}
func nsColor(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r, green: g, blue: b, alpha: a)
}

// Previous light studio background.
let bg = CGGradient(colorsSpace: space, colors: [color(0.957, 0.973, 0.976), color(0.847, 0.915, 0.933)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.49, 0.90, 0.78, 0.55), color(0.49, 0.90, 0.78, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 980, y: 560), startRadius: 0, endCenter: CGPoint(x: 980, y: 560), endRadius: 520, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.55, 0.72, 0.87, 0.45), color(0.55, 0.72, 0.87, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 140, y: 90), startRadius: 0, endCenter: CGPoint(x: 140, y: 90), endRadius: 480, options: [])

// Icon and copy, as in the original card.
if let icon = NSImage(contentsOfFile: "Resources/AppIcon-1024.png") {
    icon.draw(in: NSRect(x: 64, y: 455, width: 108, height: 108), from: .zero, operation: .sourceOver, fraction: 1)
}
func draw(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor, tracking: CGFloat = 0) {
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .kern: tracking]
    (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
}
let ink = nsColor(0.055, 0.125, 0.15)
let ink2 = nsColor(0.25, 0.35, 0.39)
let mint = nsColor(0.04, 0.49, 0.40)
draw("macOS menu-bar system monitor", x: 190, y: 515, size: 22, weight: .medium, color: mint, tracking: 0.2)
draw("Prism", x: 60, y: 350, size: 118, weight: .bold, color: ink, tracking: -3)
draw("A calm instrument panel for the", x: 64, y: 275, size: 33, weight: .medium, color: ink2, tracking: -0.4)
draw("macOS menu bar.", x: 64, y: 232, size: 33, weight: .medium, color: ink2, tracking: -0.4)
let mono: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 18, weight: .medium), .foregroundColor: ink]
("13 panels  ·  Liquid Glass  ·  2.0% idle CPU  ·  arm64 + x86_64" as NSString).draw(at: NSPoint(x: 64, y: 150), withAttributes: mono)

// Dark blue gallery tile behind the app, so the Liquid Glass panel pops.
let tileRect = NSRect(x: 798, y: 30, width: 354, height: 570)
let tilePath = NSBezierPath(roundedRect: tileRect, xRadius: 40, yRadius: 40)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 46, color: color(0.04, 0.12, 0.20, 0.38))
nsColor(0.045, 0.10, 0.12).setFill()
tilePath.fill()
ctx.restoreGState()

NSGraphicsContext.saveGraphicsState()
tilePath.addClip()
let tileBg = CGGradient(colorsSpace: space, colors: [color(0.043, 0.090, 0.110), color(0.070, 0.205, 0.190)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(tileBg, start: CGPoint(x: tileRect.minX, y: tileRect.maxY), end: CGPoint(x: tileRect.maxX, y: tileRect.minY), options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.35, 0.82, 0.68, 0.38), color(0.35, 0.82, 0.68, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 1010, y: 470), startRadius: 0, endCenter: CGPoint(x: 1010, y: 470), endRadius: 320, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.25, 0.62, 0.58, 0.34), color(0.25, 0.62, 0.58, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 850, y: 80), startRadius: 0, endCenter: CGPoint(x: 850, y: 80), endRadius: 250, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.55, 0.92, 0.82, 0.18), color(0.55, 0.92, 0.82, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 1090, y: 230), startRadius: 0, endCenter: CGPoint(x: 1090, y: 230), endRadius: 180, options: [])

// Glass frame and Dashboard screenshot.
let shotPath = getenv("OG_SHOT") != nil ? String(cString: getenv("OG_SHOT")) : "docs/screenshots-hi/dashboard-dark.png"
let panelH: CGFloat = 524
let panelW: CGFloat = panelH * 400.0 / 756.0
let panelRect = NSRect(x: tileRect.midX - panelW / 2.0, y: tileRect.midY - panelH / 2.0, width: panelW, height: panelH)
let frameRect = panelRect.insetBy(dx: -10, dy: -10)
let framePath = NSBezierPath(roundedRect: frameRect, xRadius: 28, yRadius: 28)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 36, color: color(0.01, 0.025, 0.15, 0.62))
nsColor(0.55, 0.90, 0.80, 0.18).setFill()
framePath.fill()
ctx.restoreGState()
nsColor(0.80, 0.96, 0.91, 0.36).setStroke()
framePath.lineWidth = 1.4
framePath.stroke()

if let shot = NSImage(contentsOfFile: shotPath) {
    let clip = NSBezierPath(roundedRect: panelRect, xRadius: 20, yRadius: 20)
    NSGraphicsContext.saveGraphicsState()
    clip.addClip()
    shot.draw(in: panelRect, from: .zero, operation: .sourceOver, fraction: 1)

    // Blue glass tint over the dark UI, keeping white text crisp.
    ctx.saveGState()
    ctx.setBlendMode(.color)
    ctx.setFillColor(color(0.13, 0.55, 0.45, 0.70))
    ctx.fill(panelRect)
    ctx.restoreGState()

    let sheen = CGGradient(colorsSpace: space, colors: [color(0.92, 0.99, 0.96, 0.14), color(0.92, 0.96, 1.0, 0.0)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(sheen, start: CGPoint(x: panelRect.minX, y: panelRect.maxY), end: CGPoint(x: panelRect.maxX, y: panelRect.minY), options: [])
    NSGraphicsContext.restoreGraphicsState()

    nsColor(0.88, 0.98, 0.94, 0.30).setStroke()
    clip.lineWidth = 1.1
    clip.stroke()
}

// Crisp rim highlight on the tile.
nsColor(1, 1, 1, 0.20).setStroke()
let tileRim = NSBezierPath(roundedRect: tileRect.insetBy(dx: 1, dy: 1), xRadius: 39, yRadius: 39)
tileRim.lineWidth = 1.0
tileRim.stroke()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: "docs/assets/og.png"))
print("wrote docs/assets/og.png")
