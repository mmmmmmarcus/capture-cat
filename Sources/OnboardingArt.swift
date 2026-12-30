import SwiftUI

/// Flat, outlined artwork for the setup window: a small Egyptian vocabulary built around the cat
/// from the app icon.
enum Nile {
    static let ink = Color(red: 0.08, green: 0.09, blue: 0.11)
    static let papyrus = Color(red: 0.96, green: 0.92, blue: 0.81)
    static let sand = Color(red: 0.97, green: 0.76, blue: 0.19)
    static let lapis = Color(red: 0.15, green: 0.28, blue: 0.82)
    static let terracotta = Color(red: 0.90, green: 0.34, blue: 0.18)
    static let gold = Color(red: 0.91, green: 0.70, blue: 0.23)
    static let reed = Color(red: 0.16, green: 0.58, blue: 0.36)
    static let line: CGFloat = 3

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .serif) }
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

/// The three outlines of the menu bar cat, in its own 18-unit square.
private enum CatGeometry {
    static func fit(_ path: Path, in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 18
        return path.applying(
            CGAffineTransform(translationX: rect.midX - 9 * scale, y: rect.midY - 9 * scale).scaledBy(x: scale, y: scale))
    }

    static let head: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 0.25, y: 10.25))
        p.addLine(to: CGPoint(x: 1.5, y: 1.6))
        p.addQuadCurve(to: CGPoint(x: 2.45, y: 1.25), control: CGPoint(x: 1.6, y: 0.6))
        p.addLine(to: CGPoint(x: 6, y: 4))
        p.addQuadCurve(to: CGPoint(x: 12, y: 4), control: CGPoint(x: 9, y: 3.25))
        p.addLine(to: CGPoint(x: 15.55, y: 1.25))
        p.addQuadCurve(to: CGPoint(x: 16.5, y: 1.6), control: CGPoint(x: 16.4, y: 0.6))
        p.addLine(to: CGPoint(x: 17.75, y: 10.25))
        p.addQuadCurve(to: CGPoint(x: 9, y: 17), control: CGPoint(x: 18, y: 14.85))
        p.addQuadCurve(to: CGPoint(x: 0.25, y: 10.25), control: CGPoint(x: 0, y: 14.85))
        p.closeSubpath()
        return p
    }()

    static func eye(open: CGFloat) -> Path {
        let lift = 8.5 * open
        var p = Path()
        p.move(to: CGPoint(x: 2.25, y: 9.75))
        p.addQuadCurve(to: CGPoint(x: 15.75, y: 9.75), control: CGPoint(x: 9, y: 9.75 - lift))
        p.addQuadCurve(to: CGPoint(x: 2.25, y: 9.75), control: CGPoint(x: 9, y: 9.75 + lift))
        p.closeSubpath()
        return p
    }

    static func pupil(open: CGFloat, gaze: CGSize) -> Path {
        let half = 3 * open
        let x = 9 + gaze.width * 2.2, y = 9.75 + gaze.height * 0.9
        var p = Path()
        p.move(to: CGPoint(x: x, y: y - half))
        p.addQuadCurve(to: CGPoint(x: x, y: y + half), control: CGPoint(x: x + 3.6, y: y))
        p.addQuadCurve(to: CGPoint(x: x, y: y - half), control: CGPoint(x: x - 3.6, y: y))
        p.closeSubpath()
        return p
    }
}

struct CatHeadShape: Shape {
    func path(in rect: CGRect) -> Path { CatGeometry.fit(CatGeometry.head, in: rect) }
}

struct CatEyeShape: Shape {
    var open: CGFloat = 1
    var animatableData: CGFloat {
        get { open }
        set { open = newValue }
    }
    func path(in rect: CGRect) -> Path { CatGeometry.fit(CatGeometry.eye(open: open), in: rect) }
}

struct CatPupilShape: Shape {
    var open: CGFloat = 1
    var gaze: CGSize = .zero
    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(open, .init(gaze.width, gaze.height)) }
        set {
            open = newValue.first
            gaze = CGSize(width: newValue.second.first, height: newValue.second.second)
        }
    }
    func path(in rect: CGRect) -> Path { CatGeometry.fit(CatGeometry.pupil(open: open, gaze: gaze), in: rect) }
}

/// The icon's cat as a flat mark: head, gold eye, slit pupil.
struct CatMark: View {
    var head = Nile.ink
    var eye = Nile.gold
    var outline: Color? = nil
    var open: CGFloat = 1
    var gaze: CGSize = .zero

    var body: some View {
        ZStack {
            CatHeadShape().fill(head)
            if let outline { CatHeadShape().stroke(outline, style: StrokeStyle(lineWidth: Nile.line, lineJoin: .round)) }
            CatEyeShape(open: max(open, 0.04)).fill(eye)
            CatPupilShape(open: open, gaze: gaze).fill(head)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.closeSubpath()
        }
    }
}

/// A pyramid with its shaded face.
struct Pyramid: View {
    var light = Nile.sand
    var shade = Nile.terracotta

    var body: some View {
        ZStack {
            Triangle().fill(light)
            GeometryReader { geo in
                Path { p in
                    p.move(to: CGPoint(x: geo.size.width / 2, y: 0))
                    p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                    p.addLine(to: CGPoint(x: geo.size.width * 0.62, y: geo.size.height))
                    p.closeSubpath()
                }
                .fill(shade)
            }
            Triangle().stroke(Nile.ink, style: StrokeStyle(lineWidth: Nile.line, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

/// A sun disk with short rays.
struct Sun: View {
    var disk = Nile.sand
    var rays = 12
    var ray = Nile.ink

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                ForEach(0..<rays, id: \.self) { index in
                    Capsule()
                        .fill(ray)
                        .frame(width: Nile.line + 1, height: side * 0.13)
                        .offset(y: -side * 0.43)
                        .rotationEffect(.degrees(Double(index) / Double(rays) * 360))
                }
                Circle().fill(disk).frame(width: side * 0.62)
                Circle().stroke(Nile.ink, lineWidth: Nile.line).frame(width: side * 0.62)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// A scarab seen from above: head, split wing case, six legs.
struct Scarab: View {
    var shell = Nile.lapis

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Path { p in
                    for (y, reach) in [(0.36, 0.46), (0.54, 0.5), (0.72, 0.44)] {
                        p.move(to: CGPoint(x: w * (0.5 - reach), y: h * (y + 0.07)))
                        p.addLine(to: CGPoint(x: w * 0.5, y: h * y))
                        p.addLine(to: CGPoint(x: w * (0.5 + reach), y: h * (y + 0.07)))
                    }
                }
                .stroke(Nile.ink, style: StrokeStyle(lineWidth: Nile.line, lineCap: .round, lineJoin: .round))
                Circle().fill(Nile.ink).frame(width: w * 0.3).position(x: w / 2, y: h * 0.2)
                Ellipse().fill(shell).frame(width: w * 0.56, height: h * 0.62).position(x: w / 2, y: h * 0.58)
                Ellipse().stroke(Nile.ink, lineWidth: Nile.line).frame(width: w * 0.56, height: h * 0.62).position(x: w / 2, y: h * 0.58)
                Path { p in
                    p.move(to: CGPoint(x: w / 2, y: h * 0.33))
                    p.addLine(to: CGPoint(x: w / 2, y: h * 0.89))
                    p.move(to: CGPoint(x: w * 0.25, y: h * 0.45))
                    p.addQuadCurve(to: CGPoint(x: w * 0.75, y: h * 0.45), control: CGPoint(x: w / 2, y: h * 0.36))
                }
                .stroke(Nile.ink, style: StrokeStyle(lineWidth: Nile.line, lineCap: .round))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// A paw print.
struct Paw: View {
    var color = Nile.ink

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Ellipse().fill(color).frame(width: s * 0.5, height: s * 0.42).position(x: s * 0.5, y: s * 0.68)
                ForEach(Array([(0.2, 0.42), (0.4, 0.24), (0.6, 0.24), (0.8, 0.42)].enumerated()), id: \.offset) { _, toe in
                    Ellipse().fill(color).frame(width: s * 0.17, height: s * 0.22).position(x: s * toe.0, y: s * toe.1)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The Nile as one zigzag line, the Egyptian sign for water.
struct Zigzag: Shape {
    var teeth = 6
    func path(in rect: CGRect) -> Path {
        Path { p in
            let step = rect.width / CGFloat(teeth * 2)
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            for index in 1...(teeth * 2) {
                p.addLine(to: CGPoint(x: rect.minX + step * CGFloat(index), y: index.isMultiple(of: 2) ? rect.maxY : rect.minY))
            }
        }
    }
}

/// A frieze of small signs, used as a rule between a page and its footer.
struct GlyphBand: View {
    var color = Nile.ink

    var body: some View {
        // The row is wider than any page; the clear base keeps it from widening the layout.
        Color.clear
            .frame(height: 14)
            .overlay(alignment: .leading) { row.fixedSize() }
            .clipped()
            .accessibilityHidden(true)
    }

    private var row: some View {
        HStack(spacing: 10) {
            ForEach(0..<45, id: \.self) { index in
                Group {
                    switch index % 5 {
                    case 0: CatEyeShape().fill(color).frame(width: 24, height: 24)
                    case 1: Zigzag(teeth: 3).stroke(color, style: StrokeStyle(lineWidth: 2, lineJoin: .round)).frame(width: 22, height: 8)
                    case 2: Circle().stroke(color, lineWidth: 2).frame(width: 9, height: 9)
                    case 3: Triangle().fill(color).frame(width: 11, height: 10)
                    default: Capsule().fill(color).frame(width: 3, height: 12)
                    }
                }
                .frame(height: 14)
            }
        }
    }
}

extension View {
    /// The cut-paper look: flat fill, ink outline, hard offset shadow.
    func sticker(_ fill: Color, radius: CGFloat = 18, shadow: CGFloat = 5) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Nile.ink)
                .offset(x: shadow, y: shadow)
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
            RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Nile.ink, lineWidth: Nile.line)
        }
    }
}

/// A pill button in the same cut-paper style.
struct PillButtonStyle: ButtonStyle {
    var fill = Nile.ink
    var text = Nile.papyrus
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Nile.mono(13, .bold))
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(text)
            .padding(.horizontal, 22)
            .frame(height: 42)
            .background(Pill().fill(fill))
            .overlay(Pill().strokeBorder(Nile.ink, lineWidth: Nile.line))
            .background(Pill().fill(Nile.ink).offset(x: configuration.isPressed ? 0 : 3, y: configuration.isPressed ? 0 : 4))
            .offset(x: configuration.isPressed ? 3 : 0, y: configuration.isPressed ? 3 : 0)
            .opacity(enabled ? 1 : 0.35)
            .contentShape(Pill())
    }
}

/// A stadium built from two explicit arcs, so its outline has no seam where the ends meet the sides.
struct Pill: InsettableShape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.midY), radius: radius, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.midY), radius: radius, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> Pill {
        Pill(inset: inset + amount)
    }
}

/// One keyboard key, drawn large.
struct KeyTile: View {
    let text: String
    var size: CGFloat = 96
    var lit = false

    var body: some View {
        Text(text)
            .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
            .foregroundStyle(Nile.ink)
            .frame(minWidth: size, minHeight: size)
            .padding(.horizontal, text.count > 1 ? size * 0.18 : 0)
            .sticker(lit ? Nile.sand : Nile.papyrus, radius: size * 0.22, shadow: lit ? 2 : 7)
            .offset(x: lit ? 5 : 0, y: lit ? 5 : 0)
    }
}
