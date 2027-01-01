import SwiftUI
import WidgetKit

/// Sky, sun or moon, soil and the plant, all in flat shapes.
struct SceneView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode
    let entry: GardenEntry

    var body: some View {
        let painter = ScenePainter(count: entry.garden.count, droops: entry.droops, sky: entry.sky,
                                   dark: scheme == .dark, flat: mode != .fullColor)
        Canvas { context, size in painter.draw(in: context, size: size) }
            .accessibilityElement()
            .accessibilityLabel(description)
    }

    private var description: String {
        if entry.garden.bloomed { return "Your plant is in bloom" }
        if entry.garden.count == 0 { return "A seed in the soil" }
        return entry.droops ? "Your plant is drooping" : "Your plant is growing"
    }
}

struct ScenePainter {
    let count: Int
    let droops: Bool
    let sky: Sky
    let dark: Bool
    /// Tinted and clear Home Screens turn every colour white, so there the layers differ by opacity instead.
    let flat: Bool

    func draw(in context: GraphicsContext, size: CGSize) {
        let ground = size.height * 2 / 3
        drawSky(context, size)
        drawSoil(context, size, ground: ground)
        // The plant is laid out in units: a full-grown one is 100 tall.
        let unit = min(ground * 0.82, size.width * 1.6) / 100
        let foot = CGPoint(x: size.width * 0.46, y: ground) // a little left, clear of the sun
        if count == 0 {
            drawSeed(context, foot: foot, unit: unit)
        } else {
            drawPlant(context, foot: foot, unit: unit)
        }
    }

    private func paint(_ hex: UInt32, _ opacity: Double) -> GraphicsContext.Shading {
        .color(Color(hex: hex).opacity(flat ? opacity : 1))
    }

    private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    // MARK: Sky and soil

    private var skyColors: (UInt32, UInt32) {
        switch sky {
        case .night: return (0x16234A, 0x22335F)
        case _ where dark: return (0x3B3A63, 0xA8677A) // dusk
        case .morning: return (0xEEF7FA, 0xD9EDF4)
        case .day: return (0xD4ECF5, 0xB5DCEC)
        case .evening: return (0xFBD9BC, 0xF5B08C)
        }
    }

    private func drawSky(_ context: GraphicsContext, _ size: CGSize) {
        if !flat {
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: [Color(hex: skyColors.0), Color(hex: skyColors.1)]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 2 / 3)))
        }
        let r = min(max(min(size.width, size.height) * 0.11, 8), 17)
        let x = size.width - max(r * 1.9, 24)
        let y = max(r * 1.8, 19)
        if sky == .night {
            let moon = circle(x, y, r).subtracting(circle(x - r * 0.5, y - r * 0.28, r * 0.85))
            context.fill(moon, with: paint(0xF4F1E8, 0.8))
        } else {
            context.fill(circle(x, y, r), with: paint(0xF5C842, 0.6))
        }
    }

    private func drawSoil(_ context: GraphicsContext, _ size: CGSize, ground: CGFloat) {
        context.fill(Path(CGRect(x: 0, y: ground, width: size.width, height: size.height - ground)), with: paint(0x7A4A2A, 0.2))
        let step: CGFloat = 13
        var dots = Path()
        for row in 0..<Int((size.height - ground) / step + 1) {
            for column in 0..<Int(size.width / step + 1) {
                // Scattered, but the same every time.
                let a = CGFloat((row * 37 + column * 61 + 11) % 17) / 17
                let b = CGFloat((row * 53 + column * 29 + 5) % 13) / 13
                dots.addPath(circle((CGFloat(column) + 0.15 + a * 0.7) * step,
                                    ground + 4 + (CGFloat(row) + b * 0.7) * step, 0.8 + a * 0.5))
            }
        }
        var soil = context
        soil.clip(to: Path(CGRect(x: 0, y: ground, width: size.width, height: size.height - ground)))
        soil.fill(dots, with: paint(0x5C3519, 0.3))
    }

    // MARK: Plant

    private func drawSeed(_ context: GraphicsContext, foot: CGPoint, unit: CGFloat) {
        let r = max(unit * 5, 4)
        let seed = CGRect(x: foot.x - r, y: foot.y + r * 0.7, width: r * 2, height: r * 1.4)
        context.fill(Path(ellipseIn: seed), with: paint(0xE6C48D, 1))
    }

    private func drawPlant(_ context: GraphicsContext, foot: CGPoint, unit: CGFloat) {
        let height = Self.height(day: count)
        // The stem is one curve from the foot, through a control point, to the tip.
        let control = droops ? CGPoint(x: -height * 0.05, y: height * 1.1) : CGPoint(x: 5, y: height * 0.5)
        let tip = droops ? CGPoint(x: height * 0.4, y: height * 0.55) : CGPoint(x: 0, y: height)
        func place(_ p: CGPoint) -> CGPoint { CGPoint(x: foot.x + p.x * unit, y: foot.y - p.y * unit) }
        func along(_ t: CGFloat) -> CGPoint {
            CGPoint(x: 2 * t * (1 - t) * control.x + t * t * tip.x, y: 2 * t * (1 - t) * control.y + t * t * tip.y)
        }

        var stem = Path()
        stem.move(to: place(CGPoint(x: 0, y: -1.5)))
        stem.addLine(to: foot)
        stem.addQuadCurve(to: place(tip), control: place(control))
        context.stroke(stem, with: paint(droops ? 0x7C8A4A : 0x3F8F4F, 0.9),
                       style: StrokeStyle(lineWidth: max(unit * 3.4, 2), lineCap: .round))

        func pair(at point: CGPoint, length: CGFloat, lift: CGFloat) {
            let base = place(point)
            let angle = (droops ? -58 : lift) * .pi / 180
            for side in [CGFloat(-1), 1] {
                let hex: UInt32 = side < 0 ? (droops ? 0x9BAA58 : 0x4CAF5F) : (droops ? 0x88984C : 0x3D9A50)
                context.fill(leaf(from: base, length: length * unit, angle: angle, side: side), with: paint(hex, 0.7))
            }
        }
        for (index, day) in Self.leafDays.enumerated() where count >= day {
            let length = min(24, 14 + CGFloat(count - day) * 2.5) - CGFloat(index) * 1.5
            pair(at: along(Self.height(day: day) * 0.7 / height), length: length, lift: 28)
        }
        if count >= Garden.goal {
            drawFlower(context, at: place(tip), unit: unit)
        } else {
            pair(at: tip, length: count < 3 ? 12 : 10, lift: 42)
        }
    }

    /// A new pair of leaves opens on each of these days.
    static let leafDays = [3, 6, 9, 12]

    /// Taller every single day, leaving room for the flower on the last.
    static func height(day: Int) -> CGFloat { 16 + CGFloat(min(day, Garden.goal) - 1) * 5.2 }

    private func leaf(from base: CGPoint, length: CGFloat, angle: CGFloat, side: CGFloat) -> Path {
        let along = CGPoint(x: cos(angle) * side, y: -sin(angle))
        let across = CGPoint(x: -along.y, y: along.x)
        func point(_ a: CGFloat, _ b: CGFloat) -> CGPoint {
            CGPoint(x: base.x + (along.x * a + across.x * b) * length, y: base.y + (along.y * a + across.y * b) * length)
        }
        var path = Path()
        path.move(to: base)
        path.addQuadCurve(to: point(1, 0), control: point(0.45, 0.5))
        path.addQuadCurve(to: base, control: point(0.45, -0.5))
        return path
    }

    private func drawFlower(_ context: GraphicsContext, at center: CGPoint, unit: CGFloat) {
        for petal in 0..<6 {
            let angle = CGFloat(petal) * .pi / 3 + .pi / 6
            context.fill(circle(center.x + cos(angle) * 9 * unit, center.y + sin(angle) * 9 * unit, 6.6 * unit),
                         with: paint(0xF48FB1, 0.6))
        }
        context.fill(circle(center.x, center.y, 5.6 * unit), with: paint(0xF5C842, 1))
    }
}
