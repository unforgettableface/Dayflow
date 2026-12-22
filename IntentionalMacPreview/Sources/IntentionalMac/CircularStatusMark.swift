import AppKit

/// Four independently drawn petals, each with the same circular outer arc.
/// The original square app icon remains a separate, unchanged asset.
enum CircularStatusMark {
    static func image(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            draw(in: rect)
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func draw(in rect: NSRect) {
        let colors: [(NSColor, NSColor)] = [
            (rgb(0xFFADB1), rgb(0xFE9198)), // upper right: coral
            (rgb(0x9AC7FF), rgb(0x70ACFD)), // upper left: blue
            (rgb(0x81D7D3), rgb(0x48BABC)), // lower left: teal
            (rgb(0xF9EAD7), rgb(0xDEBFA0))  // lower right: cream, contrast at 18 pt
        ]
        for (index, pair) in colors.enumerated() {
            let path = petal()
            let scale = rect.width / 18
            let angle = CGFloat(index) * .pi / 2
            let transform = AffineTransform(m11: cos(angle) * scale, m12: sin(angle) * scale,
                                            m21: -sin(angle) * scale, m22: cos(angle) * scale,
                                            tX: rect.midX, tY: rect.midY)
            path.transform(using: transform)
            NSGradient(starting: pair.0, ending: pair.1)?.draw(in: path, angle: -65)
            NSColor(calibratedWhite: 0.28, alpha: 0.13).setStroke()
            path.lineWidth = 0.22 * rect.width / 18
            path.stroke()
        }
    }

    private static func petal() -> NSBezierPath {
        let r: CGFloat = 8.5
        let a: CGFloat = 13 * .pi / 180
        let edge = NSPoint(x: r * cos(a), y: r * sin(a))
        let gap: CGFloat = 0.66
        let inner: CGFloat = 1.23
        let p = NSBezierPath()
        p.move(to: NSPoint(x: gap + inner, y: gap))
        p.line(to: NSPoint(x: 7.02, y: gap))
        p.curve(to: edge, controlPoint1: NSPoint(x: 7.94, y: gap), controlPoint2: NSPoint(x: 8.42, y: 1.04))
        p.appendArc(withCenter: .zero, radius: r, startAngle: 13, endAngle: 77, clockwise: false)
        p.curve(to: NSPoint(x: gap, y: 7.02), controlPoint1: NSPoint(x: 1.04, y: 8.42), controlPoint2: NSPoint(x: gap, y: 7.94))
        p.line(to: NSPoint(x: gap, y: gap + inner))
        p.curve(to: NSPoint(x: gap + inner, y: gap), controlPoint1: NSPoint(x: gap, y: gap + 0.43), controlPoint2: NSPoint(x: gap + 0.43, y: gap))
        p.close()
        return p
    }

    private static func rgb(_ hex: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}
