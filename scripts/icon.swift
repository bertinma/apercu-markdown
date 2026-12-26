// Dessine l'icône et écrit App/AppIcon.icns.
// Usage, depuis le dossier du projet : swift scripts/icon.swift
import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: 1)
}

func fill(_ rect: NSRect, _ radius: CGFloat, _ hex: Int) {
    color(hex).setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

/// Le « # » d'un titre Markdown, légèrement penché.
func hash(center: NSPoint, size: CGFloat, width: CGFloat) {
    let path = NSBezierPath()
    path.lineWidth = width
    path.lineCapStyle = .round
    let half = size / 2, gap = size * 0.19, slant = size * 0.09
    for side in [-gap, gap] {
        path.move(to: NSPoint(x: center.x + side - slant, y: center.y - half))
        path.line(to: NSPoint(x: center.x + side + slant, y: center.y + half))
        path.move(to: NSPoint(x: center.x - half, y: center.y + side))
        path.line(to: NSPoint(x: center.x + half, y: center.y + side))
    }
    color(0x4078f2).setStroke()
    path.stroke()
}

/// Dessin sur une toile de 1024, origine en bas à gauche. Les petites tailles n'ont que la page et le « # ».
func draw(small: Bool) {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    color(0x282c34).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(0x21252b), ending: color(0x454c5c))!.draw(in: tile, angle: 90)

    // La feuille, coin supérieur droit replié.
    let page = NSBezierPath()
    page.move(to: NSPoint(x: 262, y: 236))
    page.appendArc(from: NSPoint(x: 262, y: 818), to: NSPoint(x: 660, y: 818), radius: 34)
    page.line(to: NSPoint(x: 650, y: 818))
    page.line(to: NSPoint(x: 762, y: 706))
    page.appendArc(from: NSPoint(x: 762, y: 206), to: NSPoint(x: 262, y: 206), radius: 34)
    page.appendArc(from: NSPoint(x: 262, y: 206), to: NSPoint(x: 262, y: 818), radius: 34)
    page.close()
    color(0xfafafa).setFill()
    page.fill()
    let fold = NSBezierPath()
    fold.move(to: NSPoint(x: 650, y: 818))
    fold.line(to: NSPoint(x: 650, y: 730))
    fold.appendArc(from: NSPoint(x: 650, y: 706), to: NSPoint(x: 762, y: 706), radius: 24)
    fold.line(to: NSPoint(x: 762, y: 706))
    fold.close()
    color(0xcfd3da).setFill()
    fold.fill()

    if small {
        hash(center: NSPoint(x: 512, y: 480), size: 340, width: 62)
        return
    }
    hash(center: NSPoint(x: 388, y: 660), size: 140, width: 30)
    fill(NSRect(x: 488, y: 640, width: 150, height: 40), 20, 0x383a42)
    fill(NSRect(x: 322, y: 528, width: 380, height: 28), 14, 0xc5c8d0)
    fill(NSRect(x: 322, y: 478, width: 300, height: 28), 14, 0xc5c8d0)
    fill(NSRect(x: 310, y: 264, width: 404, height: 176), 26, 0x282c34)
    fill(NSRect(x: 342, y: 376, width: 88, height: 24), 12, 0xc678dd)
    fill(NSRect(x: 448, y: 376, width: 150, height: 24), 12, 0x61aeee)
    fill(NSRect(x: 386, y: 340, width: 190, height: 24), 12, 0x98c379)
    fill(NSRect(x: 386, y: 304, width: 100, height: 24), 12, 0xd19a66)
}

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let shrink = NSAffineTransform()
        shrink.scale(by: CGFloat(pixels) / 1024)
        shrink.concat()
        draw(small: pixels <= 64)
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
    }
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", "App/AppIcon.icns"]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil a échoué") }
print("App/AppIcon.icns écrit")
