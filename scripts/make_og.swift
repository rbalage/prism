import AppKit
import CoreGraphics

let W: CGFloat = 1200, H: CGFloat = 630
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
let ctx = NSGraphicsContext.current!.cgContext

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}
let space = CGColorSpaceCreateDeviceRGB()
// Background gradient.
let bg = CGGradient(colorsSpace: space, colors: [color(0.957, 0.973, 0.976), color(0.847, 0.915, 0.933)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])
// Soft colour fields.
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.49, 0.90, 0.78, 0.55), color(0.49, 0.90, 0.78, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 980, y: 560), startRadius: 0, endCenter: CGPoint(x: 980, y: 560), endRadius: 520, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.55, 0.72, 0.87, 0.45), color(0.55, 0.72, 0.87, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 140, y: 90), startRadius: 0, endCenter: CGPoint(x: 140, y: 90), endRadius: 480, options: [])

// Icon.
if let icon = NSImage(contentsOfFile: "Resources/AppIcon-1024.png") {
    icon.draw(in: NSRect(x: 64, y: 455, width: 108, height: 108), from: .zero, operation: .sourceOver, fraction: 1)
}

// Text.
func draw(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor, tracking: CGFloat = 0) {
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .kern: tracking]
    (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
}
let ink = NSColor(srgbRed: 0.055, green: 0.125, blue: 0.15, alpha: 1)
let ink2 = NSColor(srgbRed: 0.25, green: 0.35, blue: 0.39, alpha: 1)
let mint = NSColor(srgbRed: 0.04, green: 0.49, blue: 0.40, alpha: 1)
draw("macOS menu-bar system monitor", x: 190, y: 515, size: 22, weight: .medium, color: mint, tracking: 0.2)
draw("Prism", x: 60, y: 350, size: 118, weight: .bold, color: ink, tracking: -3)
draw("A calm instrument panel for the", x: 64, y: 275, size: 33, weight: .medium, color: ink2, tracking: -0.4)
draw("macOS menu bar.", x: 64, y: 232, size: 33, weight: .medium, color: ink2, tracking: -0.4)
let mono: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 18, weight: .medium), .foregroundColor: ink]
("12 panels  ·  Liquid Glass  ·  1.28% idle CPU  ·  arm64 + x86_64" as NSString).draw(at: NSPoint(x: 64, y: 150), withAttributes: mono)

// Screenshot on the right, in a glass frame.
let shotPath = getenv("OG_SHOT") != nil ? String(cString: getenv("OG_SHOT")) : "docs/screenshots-hi/overview-dark.png"
if let shot = NSImage(contentsOfFile: shotPath) {
    let panelRect = NSRect(x: 800, y: 36, width: 356, height: 558)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 50, color: color(0.04, 0.14, 0.17, 0.38))
    let glass = CGPath(roundedRect: panelRect.insetBy(dx: -12, dy: -12), cornerWidth: 34, cornerHeight: 34, transform: nil)
    ctx.addPath(glass)
    ctx.setFillColor(color(1, 1, 1, 0.34))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    let clip = CGPath(roundedRect: panelRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
    ctx.addPath(clip)
    ctx.clip()
    shot.draw(in: panelRect, from: .zero, operation: .sourceOver, fraction: 1)
    ctx.restoreGState()
    ctx.addPath(CGPath(roundedRect: panelRect, cornerWidth: 24, cornerHeight: 24, transform: nil))
    ctx.setStrokeColor(color(1, 1, 1, 0.32))
    ctx.setLineWidth(1.5)
    ctx.strokePath()
}

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: "docs/assets/og.png"))
print("wrote docs/assets/og.png")
