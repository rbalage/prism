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

// Deep blue glass background.
let bg = CGGradient(colorsSpace: space, colors: [color(0.025, 0.065, 0.24), color(0.075, 0.20, 0.66)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.30, 0.50, 1.0, 0.52), color(0.30, 0.50, 1.0, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 850, y: 410), startRadius: 0, endCenter: CGPoint(x: 850, y: 410), endRadius: 520, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.43, 0.30, 0.98, 0.42), color(0.43, 0.30, 0.98, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 120, y: 590), startRadius: 0, endCenter: CGPoint(x: 120, y: 590), endRadius: 470, options: [])
ctx.drawRadialGradient(CGGradient(colorsSpace: space, colors: [color(0.20, 0.72, 1.0, 0.28), color(0.20, 0.72, 1.0, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 1090, y: 60), startRadius: 0, endCenter: CGPoint(x: 1090, y: 60), endRadius: 340, options: [])

// App icon.
if let icon = NSImage(contentsOfFile: "Resources/AppIcon-1024.png") {
    icon.draw(in: NSRect(x: 64, y: 456, width: 106, height: 106), from: .zero, operation: .sourceOver, fraction: 1)
}

// Copy.
func draw(_ text: String, x: CGFloat, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor, tracking: CGFloat = 0) {
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .kern: tracking]
    (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
}
let white = nsColor(0.96, 0.98, 1.0)
let ice = nsColor(0.72, 0.82, 1.0)
let mint = nsColor(0.50, 0.92, 0.82)
draw("macOS menu-bar system monitor", x: 190, y: 510, size: 22, weight: .medium, color: mint, tracking: 0.2)
draw("Prism", x: 60, y: 344, size: 118, weight: .bold, color: white, tracking: -3)
draw("A calm instrument panel for the", x: 64, y: 268, size: 33, weight: .medium, color: ice, tracking: -0.4)
draw("macOS menu bar.", x: 64, y: 225, size: 33, weight: .medium, color: ice, tracking: -0.4)
let mono: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedSystemFont(ofSize: 18, weight: .medium), .foregroundColor: nsColor(0.84, 0.90, 1.0)]
("13 panels  ·  Liquid Glass  ·  2.0% idle CPU  ·  arm64 + x86_64" as NSString).draw(at: NSPoint(x: 64, y: 146), withAttributes: mono)

// Menu bar capsule, floating above the glass panel.
let capW: CGFloat = 384, capH: CGFloat = 36, capX: CGFloat = 814, capY: CGFloat = 579
let capRect = NSRect(x: capX, y: capY, width: capW, height: capH)
let capPath = NSBezierPath(roundedRect: capRect, xRadius: 18, yRadius: 18)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: color(0.01, 0.03, 0.16, 0.48))
nsColor(0.72, 0.82, 1.0, 0.18).setFill()
capPath.fill()
ctx.restoreGState()
nsColor(0.88, 0.93, 1.0, 0.26).setStroke()
capPath.lineWidth = 1.0
capPath.stroke()
let capFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .semibold)
let capAttrs: [NSAttributedString.Key: Any] = [.font: capFont, .foregroundColor: nsColor(0.92, 0.96, 1.0)]
("CPU 12%   MEM 53%   NET ↓ 27 KB/s" as NSString).draw(at: NSPoint(x: capX + 44, y: capY + 10.5), withAttributes: capAttrs)
// small leading glyph and trailing menu grid
let dot = NSBezierPath(ovalIn: NSRect(x: capX + 18, y: capY + 11, width: 5, height: 14))
nsColor(0.55, 0.95, 0.82).setFill()
dot.fill()
for row in 0..<2 {
    for col in 0..<2 {
        let cell = NSBezierPath(roundedRect: NSRect(x: capX + capW - 30 + CGFloat(col) * 8, y: capY + 9 + CGFloat(row) * 8, width: 6, height: 6), xRadius: 1.5, yRadius: 1.5)
        nsColor(0.90, 0.95, 1.0, 0.82).setFill()
        cell.fill()
    }
}

// Glass-framed Dashboard screenshot.
let shotPath = getenv("OG_SHOT") != nil ? String(cString: getenv("OG_SHOT")) : "docs/screenshots-hi/dashboard-dark.png"
let panelH: CGFloat = 548
let panelW: CGFloat = panelH * 400.0 / 756.0
let panelRect = NSRect(x: 861, y: 20, width: panelW, height: panelH)
let frameRect = panelRect.insetBy(dx: -10, dy: -10)
let framePath = NSBezierPath(roundedRect: frameRect, xRadius: 30, yRadius: 30)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 54, color: color(0.01, 0.025, 0.15, 0.62))
nsColor(0.55, 0.72, 1.0, 0.20).setFill()
framePath.fill()
ctx.restoreGState()
nsColor(0.84, 0.91, 1.0, 0.32).setStroke()
framePath.lineWidth = 1.5
framePath.stroke()

if let shot = NSImage(contentsOfFile: shotPath) {
    let clip = NSBezierPath(roundedRect: panelRect, xRadius: 22, yRadius: 22)
    NSGraphicsContext.saveGraphicsState()
    clip.addClip()
    shot.draw(in: panelRect, from: .zero, operation: .sourceOver, fraction: 1)

    // Tint the dark panel into blue glass while keeping the white text crisp.
    ctx.saveGState()
    ctx.setBlendMode(.color)
    ctx.setFillColor(color(0.19, 0.34, 0.95, 0.72))
    ctx.fill(panelRect)
    ctx.restoreGState()

    // Soft glass sheen from the upper-left.
    let sheen = CGGradient(colorsSpace: space, colors: [color(0.92, 0.96, 1.0, 0.16), color(0.92, 0.96, 1.0, 0.0)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(sheen, start: CGPoint(x: panelRect.minX, y: panelRect.maxY), end: CGPoint(x: panelRect.maxX, y: panelRect.minY), options: [])
    NSGraphicsContext.restoreGraphicsState()

    // Inner edge.
    nsColor(0.92, 0.96, 1.0, 0.28).setStroke()
    clip.lineWidth = 1.2
    clip.stroke()
}

// A few crisp specular highlights on the glass frame.
nsColor(1, 1, 1, 0.30).setStroke()
let topEdge = NSBezierPath()
topEdge.move(to: NSPoint(x: frameRect.minX + 32, y: frameRect.maxY - 1))
topEdge.line(to: NSPoint(x: frameRect.maxX - 32, y: frameRect.maxY - 1))
topEdge.lineWidth = 1.3
topEdge.stroke()

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: "docs/assets/og.png"))
print("wrote docs/assets/og.png")
