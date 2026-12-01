import SwiftUI
import UIKit

/// Effects the mascot can do to your UI. Each one leaves the view exactly as it was.
public enum CritterEffect: String, Sendable, CaseIterable {
    /// Catches fire, burns away to ash, then rises again.
    case burn
    /// A gleam sweeps across it, with sparkles and a little pop.
    case shine
    /// Shakes like the ground moved, with dust, then settles.
    case quake
    /// Frosts over, cracks, shatters, then thaws back.
    case freeze

    /// How long it runs, in seconds.
    public var duration: TimeInterval {
        switch self {
        case .burn: return Burn.total
        case .shine: return 1.6
        case .quake: return 1.3
        case .freeze: return Freeze.total
        }
    }

    /// Timings for `.burn`, so you can line things up with it (say "oops" once it's gone).
    public enum Burn { public static let burn = 2.6, ash = 1.7, reform = 1.8; public static var total: Double { burn + ash + reform } }
    /// Timings for `.freeze`: frosting over, holding, cracking, gone (shattered), thawing back.
    public enum Freeze { public static let frost = 1.5, hold = 0.5, crack = 0.6, gone = 0.7, thaw = 1.3; public static var total: Double { frost + hold + crack + gone + thaw } }
}

extension Critter {
    /// Do an effect to a SwiftUI view marked with `.critterTarget("id")`. `from` is where it starts
    /// (another target, like the icon that "catches" first); by default it starts at the view's leading edge.
    /// Returns how long it runs, so you can time what comes next. Needs iOS 17 or later; does nothing before.
    @MainActor @discardableResult
    public static func effect(_ effect: CritterEffect, on target: String, from origin: String? = nil) -> TimeInterval {
        var start: CGPoint? = nil
        if let origin, let o = CritterTargets.frames[origin], let t = CritterTargets.frames[target] {
            start = CGPoint(x: o.midX - t.minX, y: o.midY - t.minY)
        }
        CritterEffectCenter.shared.run(effect, on: target, origin: start)
        return effect.duration
    }

    /// Where a view marked with `.critterTarget("id")` is on screen, to place things next to it.
    @MainActor public static func frame(of target: String) -> CGRect? { CritterTargets.frames[target] }
}

@MainActor
final class CritterEffectCenter: ObservableObject {
    static let shared = CritterEffectCenter()
    struct Run: Equatable { let effect: CritterEffect; let start: Date; let origin: CGPoint? }
    @Published private(set) var runs: [String: Run] = [:]

    func run(_ effect: CritterEffect, on target: String, origin: CGPoint?) {
        let r = Run(effect: effect, start: Date(), origin: origin)
        runs[target] = r
        DispatchQueue.main.asyncAfter(deadline: .now() + effect.duration + 0.05) { [weak self] in
            if self?.runs[target] == r { self?.runs[target] = nil }
        }
    }
}

/// Lives inside `.critterTarget`, so any marked view can take an effect with no extra code.
struct CritterEffectHost: ViewModifier {
    let id: String
    @ObservedObject private var center = CritterEffectCenter.shared

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), let run = center.runs[id], !UIAccessibility.isReduceMotionEnabled {
            content.modifier(CritterEffectRenderer(run: run))
        } else {
            content
        }
    }
}

@available(iOS 17.0, *)
private struct CritterEffectRenderer: ViewModifier {
    let run: CritterEffectCenter.Run
    @State private var size: CGSize = .zero

    func body(content: Content) -> some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSince(run.start)
            let o = run.origin ?? CGPoint(x: 24, y: size.height / 2)
            styled(content, t: t, origin: o)
                .overlay {
                    CritterParticles(effect: run.effect, t: t, origin: o)
                        .padding(-CritterParticles.spill)
                        .allowsHitTesting(false)
                }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
    }

    struct BurnLook { var progress: Float; var charAmt: Float; var hot: Color; var deep: Color }
    static func burnLook(_ t: Double) -> BurnLook {
        let B = CritterEffect.Burn.self
        if t < B.burn {
            let x = t / B.burn
            return BurnLook(progress: Float(x * x * (3 - 2 * x)), charAmt: 1,
                            hot: Color(red: 1, green: 0.82, blue: 0.35), deep: Color(red: 0.85, green: 0.22, blue: 0.05))
        }
        if t < B.burn + B.ash { return BurnLook(progress: 1, charAmt: 1, hot: .orange, deep: .red) }
        let x = min(1.0, (t - B.burn - B.ash) / B.reform)
        return BurnLook(progress: Float(1 - x * x * (3 - 2 * x)), charAmt: 0,
                        hot: Color(red: 0.85, green: 1, blue: 0.92), deep: Color(red: 0.45, green: 0.78, blue: 0.68))
    }

    struct FreezeLook { var frost: Float; var cracks: Float; var alpha: Double; var scale: Double }
    static func freezeLook(_ t: Double) -> FreezeLook {
        let F = CritterEffect.Freeze.self
        let crackAt = F.frost + F.hold, goneAt = crackAt + F.crack, thawAt = goneAt + F.gone
        if t < F.frost { let x = t / F.frost; return FreezeLook(frost: Float(x * x * (3 - 2 * x)), cracks: 0, alpha: 1, scale: 1) }
        if t < crackAt { return FreezeLook(frost: 1, cracks: 0, alpha: 1, scale: 1) }
        if t < goneAt { return FreezeLook(frost: 1, cracks: Float((t - crackAt) / F.crack), alpha: 1, scale: 1) }
        if t < thawAt { return FreezeLook(frost: 1, cracks: 1, alpha: 0, scale: 1) }        // shattered: only the shards are left
        let x = min(1.0, (t - thawAt) / F.thaw)
        return FreezeLook(frost: Float(1 - x), cracks: 0, alpha: min(1.0, x * 2.2), scale: 0.92 + 0.08 * x)   // thaws back in
    }

    @ViewBuilder
    private func styled(_ content: Content, t: Double, origin o: CGPoint) -> some View {
        let lib = ShaderLibrary.bundle(.module)
        switch run.effect {
        case .burn:
            let b = Self.burnLook(t)
            content.visualEffect { v, proxy in
                v.layerEffect(lib.critterBurn(.float2(proxy.size), .float2(o), .float(b.progress), .float(Float(t)),
                                              .color(b.hot), .color(b.deep), .float(b.charAmt)), maxSampleOffset: .zero)
            }
        case .shine:
            let p: Float = Float(min(1.0, max(0.0, (t - 0.1) / 1.2)))
            let pop: Double = t < 0.9 ? 1.0 + 0.045 * sin(min(1.0, t / 0.9) * Double.pi) : 1.0
            content
                .scaleEffect(pop)
                .visualEffect { v, proxy in v.layerEffect(lib.critterShine(.float2(proxy.size), .float(p)), maxSampleOffset: .zero) }
        case .quake:
            let k: Double = max(0.0, 1.0 - t / 1.2)
            let amp: Double = 9.0 * k * k
            let dx: Double = sin(t * 58.0) * amp
            let dy: Double = cos(t * 47.0) * amp * 0.55
            let tilt: Double = sin(t * 39.0) * 1.6 * k
            content
                .offset(x: dx, y: dy)
                .rotationEffect(.degrees(tilt))
        case .freeze:
            let f = Self.freezeLook(t)
            content
                .visualEffect { v, proxy in v.layerEffect(lib.critterFreeze(.float2(proxy.size), .float2(o), .float(f.frost), .float(f.cracks)), maxSampleOffset: .zero) }
                .opacity(f.alpha)
                .scaleEffect(f.scale)
        }
    }
}

/// Embers and ash, sparkles, dust, and ice shards drawn around the view.
@available(iOS 17.0, *)
struct CritterParticles: View {
    let effect: CritterEffect
    let t: Double
    let origin: CGPoint
    static let spill: CGFloat = 90

    var body: some View {
        Canvas { ctx, size in
            guard t >= 0, t < effect.duration else { return }
            let s = CritterParticles.spill
            let card = CGRect(x: s, y: s, width: max(1, size.width - 2 * s), height: max(1, size.height - 2 * s))
            let o = CGPoint(x: card.minX + origin.x, y: card.minY + origin.y)
            let diag = hypot(card.width, card.height)
            switch effect {
            case .burn: burn(&ctx, card, o, diag)
            case .shine: shine(&ctx, card)
            case .quake: quake(&ctx, card)
            case .freeze: freeze(&ctx, card, o, diag)
            }
        }
    }

    private func rnd(_ i: Int, _ k: Int) -> Double {
        let v = sin(Double(i) * 12.9898 + Double(k) * 78.233) * 43758.5453
        return v - v.rounded(.down)
    }

    private func dot(_ ctx: inout GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ c: Color) {
        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(c))
    }

    private func burn(_ ctx: inout GraphicsContext, _ card: CGRect, _ o: CGPoint, _ diag: Double) {
        let B = CritterEffect.Burn.self
        for i in 0..<140 {
            let r1 = rnd(i, 1), r2 = rnd(i, 2), r3 = rnd(i, 3), r4 = rnd(i, 4)
            let x0 = card.minX + r2 * card.width, y0 = card.minY + r3 * card.height
            let reach = hypot(x0 - o.x, y0 - o.y) / diag
            if i < 90 {   // embers leave as the fire front passes
                let born = min(B.burn * 0.95, reach * B.burn * 0.9 + r1 * 0.35), life = 0.7 + r4 * 0.9, age = t - born
                guard age > 0, age < life else { continue }
                let p = age / life, x = x0 + sin(age * 7 + r3 * 6) * (4 + r1 * 6), y = y0 - age * (45 + r4 * 90)
                let rad = (1 - p) * (1.4 + r2 * 2.6), col = Color(red: 1, green: 0.45 + 0.45 * (1 - p), blue: 0.12 + 0.2 * (1 - p))
                dot(&ctx, x, y, rad * 2, col.opacity(0.3 * (1 - p)))
                dot(&ctx, x, y, rad, col.opacity(1 - p * p))
            } else {      // ash tumbling up once it's gone
                let born = B.burn * 0.75 + reach * 0.8 + r1 * 0.5, life = 1.4 + r4 * 0.9, age = t - born
                guard age > 0, age < life else { continue }
                let p = age / life, x = x0 + sin(age * 2.2 + r3 * 6) * 16 + age * (r2 - 0.5) * 30, y = y0 - age * (18 + r4 * 30), w = 2.2 + r2 * 3.8
                var f = Path()
                f.move(to: CGPoint(x: -w, y: 0)); f.addLine(to: CGPoint(x: 0, y: -w * 0.55)); f.addLine(to: CGPoint(x: w * 0.9, y: w * 0.1)); f.addLine(to: CGPoint(x: 0, y: w * 0.6)); f.closeSubpath()
                ctx.fill(f.applying(CGAffineTransform(translationX: x, y: y).rotated(by: age * (1.5 + r3 * 3))), with: .color(Color(white: 0.5 + 0.3 * r1).opacity((1 - p) * 0.85)))
            }
        }
    }

    private func shine(_ ctx: inout GraphicsContext, _ card: CGRect) {
        for i in 0..<16 {
            let r1 = rnd(i, 1), r2 = rnd(i, 2), r3 = rnd(i, 3)
            let born = 0.25 + r1 * 0.9, life = 0.55, age = t - born
            guard age > 0, age < life else { continue }
            let p = age / life, k = sin(p * .pi), size = (5 + r3 * 7) * k
            let x = card.minX + r2 * card.width, y = card.minY + r3 * card.height
            var star = Path()   // four-point sparkle
            for j in 0..<8 {
                let a = Double(j) * .pi / 4 - .pi / 2, rad = j % 2 == 0 ? size : size * 0.28
                let pt = CGPoint(x: x + cos(a) * rad, y: y + sin(a) * rad)
                if j == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .color(Color(red: 1, green: 0.97, blue: 0.8).opacity(k)))
        }
    }

    private func quake(_ ctx: inout GraphicsContext, _ card: CGRect) {
        for i in 0..<22 {   // dust puffs kicked out along the bottom edge
            let r1 = rnd(i, 1), r2 = rnd(i, 2), r3 = rnd(i, 3)
            let born = r1 * 0.25, life = 0.8 + r3 * 0.4, age = t - born
            guard age > 0, age < life else { continue }
            let p = age / life, side = r2 < 0.5 ? -1.0 : 1.0
            let x = card.minX + r2 * card.width + side * age * (30 + r3 * 40), y = card.maxY - age * (10 + r1 * 22)
            dot(&ctx, x, y, (4 + r3 * 8) * (0.5 + p), Color(white: 0.75).opacity(0.5 * (1 - p)))
        }
    }

    private func freeze(_ ctx: inout GraphicsContext, _ card: CGRect, _ o: CGPoint, _ diag: Double) {
        let F = CritterEffect.Freeze.self
        let burst = F.frost + F.hold + F.crack
        for i in 0..<60 {   // ice shards flying out and falling when it shatters
            let r1 = rnd(i, 1), r2 = rnd(i, 2), r3 = rnd(i, 3), r4 = rnd(i, 4)
            let age = t - burst - r1 * 0.08, life = 0.9 + r4 * 0.5
            guard age > 0, age < life else { continue }
            let x0 = card.minX + r2 * card.width, y0 = card.minY + r3 * card.height
            let dx = x0 - card.midX, dy = y0 - card.midY, len = max(1, hypot(dx, dy))
            let v = 120 + r4 * 160, p = age / life
            let x = x0 + dx / len * v * age, y = y0 + dy / len * v * age * 0.6 + 380 * age * age
            let w = 4 + r1 * 9
            var shard = Path()
            shard.move(to: CGPoint(x: 0, y: -w)); shard.addLine(to: CGPoint(x: w * 0.6, y: w * 0.4)); shard.addLine(to: CGPoint(x: -w * 0.5, y: w * 0.7)); shard.closeSubpath()
            let tr = CGAffineTransform(translationX: x, y: y).rotated(by: age * (4 + r2 * 6))
            ctx.fill(shard.applying(tr), with: .color(Color(red: 0.86, green: 0.95, blue: 1).opacity(0.9 * (1 - p))))
            ctx.stroke(shard.applying(tr), with: .color(Color.white.opacity(0.8 * (1 - p))), lineWidth: 0.8)
        }
        if t < F.frost {    // a few frosty glints along the creeping edge
            for i in 0..<18 {
                let r1 = rnd(i + 200, 1), r2 = rnd(i + 200, 2), r3 = rnd(i + 200, 3)
                let x = card.minX + r2 * card.width, y = card.minY + r3 * card.height
                let reach = hypot(x - o.x, y - o.y) / diag, when = reach * F.frost * 0.95
                let age = t - when
                guard age > 0, age < 0.4 else { continue }
                dot(&ctx, x, y, 2 + r1 * 2, Color.white.opacity(1 - age / 0.4))
            }
        }
    }
}
