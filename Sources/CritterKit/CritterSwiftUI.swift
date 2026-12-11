import SwiftUI

/// Where SwiftUI views marked with `.critterTarget("id")` are on screen.
enum CritterTargets {
    static var frames: [String: CGRect] = [:]
}

private struct CritterTargetReader: View {
    let id: String

    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { CritterTargets.frames[id] = geo.frame(in: .global) }
                .onChange(of: geo.frame(in: .global)) { frame in CritterTargets.frames[id] = frame }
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
