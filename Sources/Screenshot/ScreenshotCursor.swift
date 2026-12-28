import AppKit

@MainActor
enum ScreenshotCursor {
    // Counterclockwise in AppKit coordinates. Only the pupil moves, never the hotspot.
    enum Gaze: Int, CaseIterable {
        case right, upRight, up, upLeft, left, downLeft, down, downRight, center

        static func toward(_ start: CGPoint, from pointer: CGPoint) -> Self {
            guard !ScreenshotElementPicker.isClick(from: start, to: pointer) else { return .center }
            let angle = atan2(start.y - pointer.y, start.x - pointer.x)
            let octant = Int((angle / (.pi / 4)).rounded())
            return Self(rawValue: (octant + 8) % 8) ?? .center
        }

        // Whole cursor points keep the pupil on the same pixel grid at both 1× and 2×.
        var offset: CGPoint {
            switch self {
            case .center:    .zero
            case .right:     CGPoint(x: 3, y: 0)
            case .upRight:   CGPoint(x: 2, y: 1)
            case .up:        CGPoint(x: 0, y: 1)
            case .upLeft:    CGPoint(x: -2, y: 1)
            case .left:      CGPoint(x: -3, y: 0)
            case .downLeft:  CGPoint(x: -2, y: -1)
            case .down:      CGPoint(x: 0, y: -1)
            case .downRight: CGPoint(x: 2, y: -1)
            }
        }
    }

    private static let cats = Gaze.allCases.map { makeCursor(gaze: $0) }
    private static let ocr = makeCursor(gaze: nil)
    private static let size = NSSize(width: 34, height: 31)
    private static let hotSpot = NSPoint(x: 17, y: 14)
    private static let artworkScale: CGFloat = 1.16

    static func cursor(for mode: ScreenshotCaptureMode, gaze: Gaze = .center) -> NSCursor {
        switch mode {
        case .screenshot: cats[gaze.rawValue]
        case .window: cats[Gaze.center.rawValue]
        case .ocr: ocr
        case .inspect: .crosshair
        }
    }

    private static func makeCursor(gaze: Gaze?) -> NSCursor {
        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.translateBy(x: hotSpot.x, y: rect.height - hotSpot.y)
            context.scaleBy(x: artworkScale, y: -artworkScale)
            context.translateBy(x: -9, y: -9.75)
            drawHead(in: context)
            if let gaze { drawEye(in: context, gaze: gaze) }
            context.restoreGState()
            if gaze == nil {
                let configuration = NSImage.SymbolConfiguration(pointSize: 9, weight: .bold)
                    .applying(.init(paletteColors: [.white]))
                if let glyph = NSImage(systemSymbolName: "textformat", accessibilityDescription: nil)?
                    .withSymbolConfiguration(configuration) {
                    glyph.draw(in: NSRect(x: hotSpot.x - glyph.size.width / 2,
                        y: rect.height - hotSpot.y - glyph.size.height / 2, width: glyph.size.width, height: glyph.size.height))
                }
            }
            return true
        }
        return NSCursor(image: image, hotSpot: hotSpot)
    }

    // Match MenuBarCat.svg in its original coordinate system, including the curved chin.
    private static func drawHead(in context: CGContext) {
        let head = CGMutablePath()
        head.move(to: CGPoint(x: 0.25, y: 10.25))
        head.addLine(to: CGPoint(x: 1.5, y: 1.6))
        head.addQuadCurve(to: CGPoint(x: 2.45, y: 1.25), control: CGPoint(x: 1.6, y: 0.6))
        head.addLine(to: CGPoint(x: 6, y: 4))
        head.addQuadCurve(to: CGPoint(x: 12, y: 4), control: CGPoint(x: 9, y: 3.25))
        head.addLine(to: CGPoint(x: 15.55, y: 1.25))
        head.addQuadCurve(to: CGPoint(x: 16.5, y: 1.6), control: CGPoint(x: 16.4, y: 0.6))
        head.addLine(to: CGPoint(x: 17.75, y: 10.25))
        head.addQuadCurve(to: CGPoint(x: 9, y: 17), control: CGPoint(x: 18, y: 14.85))
        head.addQuadCurve(to: CGPoint(x: 0.25, y: 10.25), control: CGPoint(x: 0, y: 14.85))
        head.closeSubpath()

        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 1), blur: 2, color: NSColor.black.withAlphaComponent(0.5).cgColor)
        context.setLineJoin(.round)
        context.setLineWidth(2)
        context.setStrokeColor(NSColor.white.cgColor)
        context.setFillColor(NSColor.white.cgColor)
        context.addPath(head)
        context.drawPath(using: .fillStroke)
        context.restoreGState()
        context.setFillColor(NSColor.black.cgColor)
        context.addPath(head)
        context.fillPath()
    }

    private static func drawEye(in context: CGContext, gaze: Gaze) {
        let eye = CGMutablePath()
        eye.move(to: CGPoint(x: 2.25, y: 9.75))
        eye.addQuadCurve(to: CGPoint(x: 15.75, y: 9.75), control: CGPoint(x: 9, y: 1.25))
        eye.addQuadCurve(to: CGPoint(x: 2.25, y: 9.75), control: CGPoint(x: 9, y: 18.25))
        eye.closeSubpath()
        context.addPath(eye)
        context.setFillColor(NSColor.white.cgColor)
        context.fillPath()

        let halfHeight: CGFloat = 3
        context.translateBy(x: 9 + gaze.offset.x / artworkScale, y: 9.75 - gaze.offset.y / artworkScale)
        context.move(to: CGPoint(x: 0, y: -halfHeight))
        context.addQuadCurve(to: CGPoint(x: 0, y: halfHeight), control: CGPoint(x: 3.6, y: 0))
        context.addQuadCurve(to: CGPoint(x: 0, y: -halfHeight), control: CGPoint(x: -3.6, y: 0))
        context.setFillColor(NSColor.black.cgColor)
        context.fillPath()
    }
}
