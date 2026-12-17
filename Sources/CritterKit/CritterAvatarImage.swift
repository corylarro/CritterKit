import SwiftUI
import UIKit

/// A still picture of the mascot's head, for long lists: chat rows, comments, leaderboards.
/// It doesn't animate, so a screen can show hundreds of them. Use `CritterFace(framing: .head)` where one live avatar matters.
///
///     CritterAvatarImage()                       // the mascot passed to Critter.start
///         .frame(width: 32, height: 32)
///         .clipShape(Circle())
public struct CritterAvatarImage: View {
    let mascotID: String?
    @StateObject private var loader = CritterAvatarLoader()

    public init(_ mascotID: String? = nil) { self.mascotID = mascotID }

    public var body: some View {
        ZStack {
            if let image = loader.image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Color.clear
            }
        }
        .accessibilityLabel("Mascot")
        .task(id: mascotID ?? "") {
            await loader.load(mascotID ?? CritterOverlay.shared.currentConfiguration.mascotID)
        }
    }
}

@MainActor
final class CritterAvatarLoader: ObservableObject {
    @Published var image: UIImage?
    private static let cache = NSCache<NSString, UIImage>()
    private static var inflight: [String: Task<UIImage?, Never>] = [:]

    func load(_ id: String?) async {
        guard let id, !id.isEmpty else { return }
        if let hit = Self.cache.object(forKey: id as NSString) { image = hit; return }
        let task = Self.inflight[id] ?? Task { await Self.fetch(id) }
        Self.inflight[id] = task
        let result = await task.value
        Self.inflight[id] = nil
        if let result { Self.cache.setObject(result, forKey: id as NSString); image = result }
    }

    /// The head from the mascot's resting pose: the face box from its painting, widened to take in the whole head.
    private static func fetch(_ id: String) async -> UIImage? {
        guard let url = URL(string: "https://www.critterkit.com/api/mascot?id=\(id)"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let atlasURL = (json["atlas"] as? String).flatMap(URL.init(string:)),
              let meta = json["atlasMeta"] as? [String: Any], let size = (meta["size"] as? NSNumber)?.doubleValue,
              let body = (meta["boxes"] as? [[String: Any]])?.first,
              let face = (json["atlasFace"] as? [String: Any])?["box"] as? [String: Any],
              let (imgData, _) = try? await URLSession.shared.data(from: atlasURL),
              let atlas = UIImage(data: imgData)?.cgImage else { return nil }
        let n = { (d: [String: Any], k: String) -> Double in (d[k] as? NSNumber)?.doubleValue ?? 0 }
        let by = n(body, "y"), bw = n(body, "w")
        let fx = n(face, "x"), fy = n(face, "y"), fw = n(face, "w"), fh = n(face, "h")
        let top = max(by, fy - fh * 1.1), bottom = fy + fh * 1.35
        let side = min(max(fw * 1.9, (bottom - top) * 1.02), max(bw, bottom - top))
        let cx = fx + fw / 2, cy = (top + bottom) / 2
        // the atlas may be stored at a different resolution than the cell size it was measured in
        let scale = Double(atlas.width) / (size * Double((meta["cols"] as? NSNumber)?.intValue ?? 4))
        var r = CGRect(x: (cx - side / 2) * scale, y: (cy - side / 2) * scale, width: side * scale, height: side * scale).integral
        r = r.intersection(CGRect(x: 0, y: 0, width: min(atlas.width, Int(size * scale)), height: min(atlas.height, Int(size * scale))))
        guard !r.isEmpty, let crop = atlas.cropping(to: r) else { return nil }
        return UIImage(cgImage: crop)
    }
}
