import SwiftUI

/// Where SwiftUI views marked with `.critterTarget("id")` are on screen.
enum CritterTargets {
    static var frames: [String: CGRect] = [:]
    /// The target Critter is on right now (sitting, peeking, pointing). While it moves, Critter moves with it.
    static var active: String?
    private static var queued = false

    static func update(_ id: String, _ frame: CGRect) {
        frames[id] = frame
        guard id == active, !queued else { return }
        // At most one update per frame, with the latest position
        queued = true
        Task { @MainActor in
            queued = false
            guard let id = active, let r = frames[id] else { return }
            CritterOverlay.shared.call("Pip.track", [["x": Double(r.minX), "y": Double(r.minY), "w": Double(r.width), "h": Double(r.height)]])
        }
    }
}

private struct CritterTargetReader: View {
    let id: String

    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { CritterTargets.update(id, geo.frame(in: .global)) }
                .onChange(of: geo.frame(in: .global)) { frame in CritterTargets.update(id, frame) }
        }
    }
}

public extension View {
    /// Name a view so Critter can walk to it (`Critter.point(at: "email")`) or do an effect to it (`Critter.effect(.burn, on: "streak")`).
    /// Taps on it also count for dashboard moments ("when someone taps upgrade, celebrate").
    func critterTarget(_ id: String) -> some View {
        background(CritterTargetReader(id: id))
            .modifier(CritterEffectHost(id: id))
            .simultaneousGesture(TapGesture().onEnded { Task { @MainActor in Critter.tapped(id) } })
    }

    /// Name a screen for dashboard moments like "when someone visits /thank-you". Put it on the screen's root view.
    ///
    ///     ThankYouView().critterScreen("thank-you")
    func critterScreen(_ name: String) -> some View {
        onAppear { Task { @MainActor in Critter.screen(name) } }
    }

    /// Start Critter when this view appears. Put it on your root view.
    func critterMascot(_ configuration: Critter.Configuration = Critter.Configuration()) -> some View {
        onAppear {
            Task { @MainActor in Critter.start(configuration) }
        }
    }
}
