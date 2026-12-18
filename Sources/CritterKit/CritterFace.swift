import SwiftUI
import UIKit
import WebKit

/// A mascot that lives inside your layout instead of floating over it: a big face for a header,
/// or a small head for an avatar. Its eyes follow touches, it blinks, talks and reacts.
///
///     CritterFace(framing: .face, leansOut: true)      // header: it leans out over the bottom edge now and then
///         .frame(height: 280)
///     CritterFace(framing: .head)                      // avatar
///         .frame(width: 44, height: 44)
///         .clipShape(Circle())
///
/// Drive it with a controller when you want it to react to something:
///
///     @StateObject var face = CritterFaceController()
///     CritterFace(controller: face)
///     face.react(.success); face.say("Saved!")
public struct CritterFace: View {
    public enum Framing: String {
        /// A close-up that fills a header.
        case face
        /// The whole head, for avatars.
        case head
        /// The whole mascot standing, sized to fit: for success, loading and empty screens.
        case body
    }

    let mascotID: String?
    let framing: Framing
    let leansOut: Bool
    let controller: CritterFaceController?

    /// - Parameters:
    ///   - mascotID: The painted mascot to show. Leave it out to use the one passed to `Critter.start`.
    ///   - framing: `.face` fills a header with a close-up; `.head` fits the whole head, for avatars; `.body` shows the whole mascot.
    ///   - leansOut: Now and then the mascot ducks, then pops up with its hands on the bottom edge and looks down at your content.
    ///     Needs the lean-out pose from the free pose pack.
    public init(_ mascotID: String? = nil, framing: Framing = .face, leansOut: Bool = false, controller: CritterFaceController? = nil) {
        self.mascotID = mascotID
        self.framing = framing
        self.leansOut = leansOut
        self.controller = controller
    }

    public var body: some View {
        GeometryReader { geo in
            // When it leans out, its hands rest a little past the bottom edge, so the web view reaches below the frame
            let overhang: CGFloat = leansOut ? min(36, geo.size.height * 0.14) : 0
            CritterFaceWeb(mascotID: mascotID ?? CritterOverlay.shared.currentConfiguration.mascotID, usesAppMascot: mascotID == nil,
                           framing: framing, leansOut: leansOut, frameHeight: geo.size.height, overhang: overhang, controller: controller)
                .frame(width: geo.size.width, height: geo.size.height + overhang, alignment: .top)
        }
        .accessibilityElement()
        .accessibilityLabel("Mascot")
        .accessibilityAddTraits(.isImage)
    }
}

/// Sends reactions to a `CritterFace`.
@MainActor
public final class CritterFaceController: ObservableObject {
    weak var web: CritterFaceWebView?
    private var pending: [String] = []

    public init() {}

    public func react(_ mood: Critter.Mood, for seconds: TimeInterval = 2.4) { send("Pip.react", mood.rawValue, Int(seconds * 1000)) }
    public func set(_ mood: Critter.Mood) { send("Pip.setState", mood.rawValue) }
    public func say(_ text: String, for seconds: TimeInterval = 2.6) { send("Pip.say", text, Int(seconds * 1000)) }
    /// Lean out over the bottom edge right now (needs `leansOut: true` and the lean-out pose).
    public func leanOut() { send("Pip.peer") }
    public func look(at point: CGPoint) { send("Pip.lookAt", Double(point.x), Double(point.y)) }
    /// Cover its eyes, for example while a password is typed.
    public func coverEyes(_ covered: Bool = true) { send("Pip.cover", covered) }
    /// Hold up a sign with your text (pose pack).
    public func sign(_ text: String, for seconds: TimeInterval = 3.4) { send("Pip.sign", text, Int(seconds * 1000)) }
    /// A thumbs up (pose pack).
    public func thumbsUp(say text: String? = nil) { send("Pip.thumbsUp", text ?? "") }

    func attached(_ web: CritterFaceWebView) {
        self.web = web
        let queued = pending
        pending.removeAll()
        queued.forEach { web.run($0) }
    }

    private func send(_ fn: String, _ args: Any...) {
        guard let data = try? JSONSerialization.data(withJSONObject: args), let json = String(data: data, encoding: .utf8) else { return }
        let js = "(function(){ \(fn).apply(null, \(json)); })();"
        if let web, web.loaded { web.run(js) } else { pending.append(js) }
    }
}

/// The web view behind a CritterFace. Touches below the frame (the lean-out overhang) fall through to the app.
final class CritterFaceWebView: WKWebView, WKNavigationDelegate {
    var loaded = false
    var frameHeight: CGFloat = 0
    var initConfig: [String: Any] = [:]

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard point.y <= frameHeight else { return nil }
        return super.hitTest(point, with: event)
    }

    var usesAppMascot = false
    private var shown = false

    /// Fades in once the mascot is drawn, instead of popping in after a blank moment.
    func mascotReady() {
        guard !shown else { return }
        shown = true
        UIView.animate(withDuration: 0.35, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
            self.alpha = 1
        }
    }

    func prepareToAppear() {
        alpha = 0
        // If it never reports ready (offline, no painted mascot), show what's there anyway
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.mascotReady() }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        // No mascot ID given and Critter.start hasn't run yet: wait for it (up to 10 seconds) instead of showing the drawn default
        if usesAppMascot, initConfig["mascot"] == nil { waitForAppMascot(tries: 40); return }
        sendInit()
    }

    private func waitForAppMascot(tries: Int) {
        if let id = CritterOverlay.shared.currentConfiguration.mascotID { initConfig["mascot"] = id; sendInit(); return }
        guard tries > 0 else { sendInit(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.waitForAppMascot(tries: tries - 1) }
    }

    func sendInit() {
        guard loaded, let data = try? JSONSerialization.data(withJSONObject: [initConfig]), let json = String(data: data, encoding: .utf8) else { return }
        run("(function(){ Pip.init.apply(null, \(json)); })();")
    }

    func run(_ js: String) {
        evaluateJavaScript(js) { _, error in
            if let error { CritterOverlay.log("face script error: \(error.localizedDescription)") }
        }
    }
}

struct CritterFaceWeb: UIViewRepresentable {
    let mascotID: String?
    var usesAppMascot = false
    let framing: CritterFace.Framing
    let leansOut: Bool
    let frameHeight: CGFloat
    let overhang: CGFloat
    let controller: CritterFaceController?

    func makeUIView(context: Context) -> CritterFaceWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        let relay = CritterFaceMessages()
        cfg.userContentController.add(relay, name: "pip")
        let web = CritterFaceWebView(frame: .zero, configuration: cfg)
        relay.web = web
        web.prepareToAppear()
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = web
        if #available(iOS 16.4, *) { web.isInspectable = true }
        configure(web)
        if let url = Bundle.module.url(forResource: "pip-mobile", withExtension: "html"),
           let html = try? String(contentsOf: url, encoding: .utf8) {
            web.loadHTMLString(html, baseURL: URL(string: "https://www.critterkit.com/"))
        } else {
            CritterOverlay.log("could not find pip-mobile.html in the package resources")
        }
        controller?.attached(web)
        return web
    }

    func updateUIView(_ web: CritterFaceWebView, context: Context) {
        let before = web.initConfig
        configure(web)
        // Small height changes during layout animations aren't worth setting the mascot up again
        var a = before, b = web.initConfig
        let h0 = (a.removeValue(forKey: "height") as? Double) ?? 0, h1 = (b.removeValue(forKey: "height") as? Double) ?? 0
        if (a as NSDictionary) != (b as NSDictionary) || abs(h0 - h1) > 2 { web.sendInit() } else { web.initConfig["height"] = h0 }
        if controller?.web !== web { controller?.attached(web) }
    }

    private func configure(_ web: CritterFaceWebView) {
        web.frameHeight = frameHeight
        web.usesAppMascot = usesAppMascot
        var c: [String: Any] = ["framing": framing.rawValue, "peer": leansOut, "height": Double(frameHeight), "sleepAfter": 0]
        if let id = mascotID ?? (web.initConfig["mascot"] as? String) { c["mascot"] = id }
        web.initConfig = c
    }
}

/// Passes the face's page messages to its web view without keeping it alive.
final class CritterFaceMessages: NSObject, WKScriptMessageHandler {
    weak var web: CritterFaceWebView?

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let m = message.body as? [String: Any], let type = m["type"] as? String else { return }
        let target = web
        if type == "ready" || type == "error" { Task { @MainActor in target?.mascotReady() } }
    }
}
