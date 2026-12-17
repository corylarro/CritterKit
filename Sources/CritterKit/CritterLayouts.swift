import SwiftUI

// Ready-made screens with the mascot built in. Each one is plain SwiftUI you can restyle:
// pass your own colors and text, or copy the source into your app and change anything.

/// A greeting header: the mascot peeks up into it, follows touches, says hello by time of day,
/// and now and then leans out over the bottom edge.
///
///     CritterGreetingHeader(title: "Ready for a quiet ten minutes?", chips: ["6 day streak", "12 min today"]) {
///         startSession()
///     }
public struct CritterGreetingHeader: View {
    let title: String
    let chips: [String]
    let buttonTitle: String
    let tint: Color
    let background: [Color]
    let action: () -> Void
    @StateObject private var face = CritterFaceController()

    public init(title: String, chips: [String] = [], buttonTitle: String = "Start", tint: Color = Color(red: 0.16, green: 0.13, blue: 0.31),
                background: [Color] = [Color(red: 0.90, green: 0.88, blue: 1.0), Color(red: 1.0, green: 0.85, blue: 0.76)],
                action: @escaping () -> Void) {
        self.title = title
        self.chips = chips
        self.buttonTitle = buttonTitle
        self.tint = tint
        self.background = background
        self.action = action
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 5 ? "Still up?" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                CritterBottomRounded(radius: 36)
                    .fill(LinearGradient(colors: background, startPoint: .top, endPoint: .bottom))
                    .ignoresSafeArea(edges: .top)
                CritterFace(framing: .face, leansOut: true, controller: face)
            }
            .frame(height: 280)
            .zIndex(1)

            VStack(alignment: .leading, spacing: 12) {
                Text(greeting).font(.subheadline).foregroundStyle(.secondary)
                Text(title).font(.title.weight(.bold)).foregroundStyle(tint)
                if !chips.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(chips, id: \.self) { chip in
                            Text(chip).font(.footnote)
                                .padding(.horizontal, 11).padding(.vertical, 6)
                                .background(Capsule().fill(.background))
                                .overlay(Capsule().stroke(tint.opacity(0.08)))
                        }
                    }
                }
                Spacer(minLength: 16)
                Button {
                    face.react(.success)
                    face.say("Here we go.")
                    action()
                } label: {
                    Text(buttonTitle).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 17)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
                .background(RoundedRectangle(cornerRadius: 18).fill(tint))
            }
            .padding(24)
        }
        .onAppear {
            let morning = Calendar.current.component(.hour, from: Date()) < 12
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { face.say(morning ? "Morning! Want to start the day calm?" : "Hey, nice to see you.") }
        }
    }
}

/// An empty state: the mascot peeks over the card and cheers when the first thing gets added.
///
///     CritterEmptyState(title: "Nothing on your list yet", message: "Add one small thing.", buttonTitle: "Add your first task") {
///         addTask()
///     }
public struct CritterEmptyState: View {
    let title: String
    let message: String
    let buttonTitle: String
    let tint: Color
    let action: () -> Void
    @StateObject private var face = CritterFaceController()

    public init(title: String, message: String, buttonTitle: String, tint: Color = .accentColor, action: @escaping () -> Void) {
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 0) {
            CritterFace(framing: .face, controller: face)
                .frame(width: 230, height: 160)
                .padding(.bottom, -4)
            VStack(spacing: 6) {
                Text(title).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                Text(message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button {
                    face.react(.success)
                    face.say("First one! That's how it starts.")
                    action()
                } label: {
                    Text(buttonTitle).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
                .background(RoundedRectangle(cornerRadius: 14).fill(tint))
                .padding(.top, 14)
            }
            .padding(22)
            .background(RoundedRectangle(cornerRadius: 26).fill(.background).shadow(color: .black.opacity(0.12), radius: 24, y: 14))
        }
        .padding(.horizontal, 20)
    }
}

/// A success screen: the mascot celebrates as soon as it appears, while the numbers count up.
///
///     CritterSuccessScreen(title: "Workout complete", message: "That's four this week.",
///                          stats: [("32", "minutes"), ("286", "calories"), ("4", "this week")]) { dismiss() }
public struct CritterSuccessScreen: View {
    let title: String
    let message: String
    let stats: [(value: String, label: String)]
    let buttonTitle: String
    let background: Color
    let accent: Color
    let action: () -> Void
    @StateObject private var face = CritterFaceController()
    @State private var shown = false

    public init(title: String, message: String, stats: [(value: String, label: String)] = [], buttonTitle: String = "Done",
                background: Color = Color(red: 0.06, green: 0.23, blue: 0.20), accent: Color = Color(red: 1.0, green: 0.83, blue: 0.35),
                action: @escaping () -> Void) {
        self.title = title
        self.message = message
        self.stats = stats
        self.buttonTitle = buttonTitle
        self.background = background
        self.accent = accent
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 0) {
            ZStack {
                ForEach(0..<2) { i in
                    Circle().stroke(accent.opacity(0.5), lineWidth: 2)
                        .frame(width: 210, height: 210)
                        .scaleEffect(shown ? 1.9 : 0.4)
                        .opacity(shown ? 0 : 0.9)
                        .animation(.easeOut(duration: 1.6).delay(0.35 + Double(i) * 0.25), value: shown)
                }
                CritterFace(framing: .head, controller: face)
                    .frame(width: 190, height: 190)
            }
            .frame(height: 240)
            Text(title).font(.largeTitle.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.center).padding(.top, 18)
            Text(message).font(.subheadline).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center).padding(.top, 6)
            if !stats.isEmpty {
                HStack(spacing: 10) {
                    ForEach(Array(stats.enumerated()), id: \.offset) { _, s in
                        VStack(spacing: 2) {
                            Text(s.value).font(.title2.weight(.bold).monospacedDigit()).foregroundStyle(.white)
                            Text(s.label).font(.caption).foregroundStyle(.white.opacity(0.65))
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.07)))
                    }
                }
                .padding(.top, 22)
            }
            Spacer(minLength: 18)
            Button(action: action) {
                Text(buttonTitle).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color(red: 0.11, green: 0.16, blue: 0.13))
            .background(RoundedRectangle(cornerRadius: 18).fill(accent))
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(background.ignoresSafeArea())
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                shown = true
                face.react(.success, for: 2.6)
            }
        }
    }
}

/// A rectangle with only its bottom corners rounded (works back to iOS 15).
struct CritterBottomRounded: Shape {
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(roundedRect: rect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: radius, height: radius)).cgPath)
    }
}
