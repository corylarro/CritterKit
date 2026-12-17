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
                CritterFace(framing: .body, controller: face)
                    .frame(width: 200, height: 220)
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

// MARK: - Assistant chat

/// One message in a `CritterAssistantChat`. Give assistant messages a mood and the avatar reacts as the message lands.
public struct CritterChatMessage: Identifiable, Equatable {
    public let id: UUID
    public let text: String
    public let fromUser: Bool
    public let mood: Critter.Mood?

    public init(_ text: String, fromUser: Bool, mood: Critter.Mood? = nil, id: UUID = UUID()) {
        self.id = id
        self.text = text
        self.fromUser = fromUser
        self.mood = mood
    }
}

/// An assistant chat with the mascot as its face: it thinks while a reply is on the way and reacts to what it says.
///
///     CritterAssistantChat(name: "Pip", subtitle: "Your budget buddy", messages: messages, isThinking: waiting) { text in
///         send(text)
///     }
public struct CritterAssistantChat: View {
    let name: String
    let subtitle: String
    let messages: [CritterChatMessage]
    let isThinking: Bool
    let tint: Color
    let onSend: (String) -> Void
    @StateObject private var face = CritterFaceController()
    @State private var draft = ""

    public init(name: String, subtitle: String = "", messages: [CritterChatMessage], isThinking: Bool = false,
                tint: Color = Color(red: 0.11, green: 0.10, blue: 0.16), onSend: @escaping (String) -> Void) {
        self.name = name
        self.subtitle = subtitle
        self.messages = messages
        self.isThinking = isThinking
        self.tint = tint
        self.onSend = onSend
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                CritterFace(framing: .head, controller: face)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(tint.opacity(0.06)))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(name).font(.headline)
                    if !subtitle.isEmpty { Text(isThinking ? "Thinking…" : subtitle).font(.footnote).foregroundStyle(.secondary) }
                }
                Spacer()
            }
            .padding(.horizontal, 18).padding(.vertical, 12)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(messages) { m in
                            HStack(alignment: .bottom, spacing: 8) {
                                if m.fromUser { Spacer(minLength: 50) }
                                if !m.fromUser {
                                    CritterAvatarImage()
                                        .frame(width: 26, height: 26)
                                        .background(Circle().fill(tint.opacity(0.06)))
                                        .clipShape(Circle())
                                }
                                Text(m.text)
                                    .font(.body)
                                    .padding(.horizontal, 14).padding(.vertical, 10)
                                    .foregroundStyle(m.fromUser ? Color.white : Color.primary)
                                    .background(RoundedRectangle(cornerRadius: 20).fill(m.fromUser ? tint : Color(.secondarySystemBackground)))
                                if !m.fromUser { Spacer(minLength: 50) }
                            }
                            .id(m.id)
                            .transition(.scale(scale: 0.92, anchor: m.fromUser ? .bottomTrailing : .bottomLeading).combined(with: .opacity))
                        }
                        if isThinking {
                            HStack { CritterTypingDots(); Spacer() }.id("typing")
                        }
                    }
                    .padding(16)
                    .animation(.spring(response: 0.35, dampingFraction: 0.75), value: messages)
                }
                .onChange(of: messages) { list in
                    withAnimation { proxy.scrollTo(list.last?.id, anchor: .bottom) }
                    if let last = list.last, !last.fromUser, let mood = last.mood { face.react(mood) }
                }
            }
            HStack(spacing: 8) {
                TextField("Ask anything", text: $draft)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Capsule().fill(Color(.secondarySystemBackground)))
                    .onSubmit(send)
                Button("Send", action: send)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .foregroundStyle(.white)
                    .background(Capsule().fill(tint))
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(14)
        }
        .onChange(of: isThinking) { thinking in face.set(thinking ? .thinking : .idle) }
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draft = ""
        onSend(text)
    }
}

struct CritterTypingDots: View {
    @State private var on = false
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { i in
                Circle().fill(Color.secondary.opacity(0.6)).frame(width: 7, height: 7)
                    .offset(y: on ? -3 : 1)
                    .animation(.easeInOut(duration: 0.45).repeatForever().delay(Double(i) * 0.15), value: on)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemBackground)))
        .onAppear { on = true }
    }
}

// MARK: - Loading

/// A loading screen with company: the mascot thinks while tips rotate under a progress bar, then cheers when it's done.
///
///     CritterLoadingScreen(title: "Building your plan", tips: ["Looking at your spending…", "Almost there…"],
///                          progress: progress, isDone: done, doneTitle: "Your plan is ready")
public struct CritterLoadingScreen: View {
    let title: String
    let tips: [String]
    let progress: Double?
    let isDone: Bool
    let doneTitle: String
    let doneMessage: String
    let tint: Color
    @StateObject private var face = CritterFaceController()
    @State private var tip = 0

    public init(title: String, tips: [String] = [], progress: Double? = nil, isDone: Bool = false,
                doneTitle: String = "All done", doneMessage: String = "", tint: Color = Color(red: 0.24, green: 0.42, blue: 1.0)) {
        self.title = title
        self.tips = tips
        self.progress = progress
        self.isDone = isDone
        self.doneTitle = doneTitle
        self.doneMessage = doneMessage
        self.tint = tint
    }

    public var body: some View {
        VStack(spacing: 0) {
            CritterFace(framing: .body, controller: face)
                .frame(width: 180, height: 190)
            Text(isDone ? doneTitle : title).font(.title2.weight(.semibold)).multilineTextAlignment(.center).padding(.top, 26)
            Text(isDone ? doneMessage : (tips.isEmpty ? "" : tips[tip % tips.count]))
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .frame(minHeight: 44, alignment: .top).padding(.top, 6)
                .id(isDone ? -1 : tip).transition(.opacity)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(tint.opacity(0.15))
                    Capsule().fill(tint).frame(width: g.size.width * CGFloat(isDone ? 1 : min(max(progress ?? 0.35, 0), 1)))
                        .animation(.easeOut(duration: 0.5), value: progress)
                }
            }
            .frame(width: 240, height: 8)
            .padding(.top, 18)
            .opacity(progress == nil && !isDone ? 0 : 1)
        }
        .padding(30)
        .onAppear { face.set(isDone ? .idle : .thinking) }
        .onChange(of: isDone) { done in
            if done { face.set(.idle); face.react(.success, for: 2.4) } else { face.set(.thinking) }
        }
        .onReceive(Timer.publish(every: 2.6, on: .main, in: .common).autoconnect()) { _ in
            guard !isDone, tips.count > 1 else { return }
            withAnimation(.easeInOut(duration: 0.3)) { tip += 1 }
        }
    }
}

// MARK: - Offline and errors

/// An error screen with a mascot that owns the moment: worried, thinks while it retries, relieved when it works.
///
///     CritterErrorScreen(title: "Lost the connection", message: "Your changes are saved on this phone.") {
///         await sync()      // return true when it worked
///     }
public struct CritterErrorScreen: View {
    let title: String
    let message: String
    let buttonTitle: String
    let fixedTitle: String
    let fixedMessage: String
    let tint: Color
    let retry: @MainActor () async -> Bool
    @StateObject private var face = CritterFaceController()
    @State private var trying = false
    @State private var fixed = false

    public init(title: String, message: String, buttonTitle: String = "Try again", fixedTitle: String = "All good",
                fixedMessage: String = "Everything is back to normal.", tint: Color = Color(red: 0.94, green: 0.39, blue: 0.24),
                retry: @escaping @MainActor () async -> Bool) {
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.fixedTitle = fixedTitle
        self.fixedMessage = fixedMessage
        self.tint = tint
        self.retry = retry
    }

    public var body: some View {
        VStack(spacing: 0) {
            CritterFace(framing: .body, controller: face)
                .frame(width: 170, height: 200)
            Text(fixed ? fixedTitle : title).font(.title2.weight(.semibold)).multilineTextAlignment(.center).padding(.top, 24)
            Text(fixed ? fixedMessage : message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.top, 8)
            if !fixed {
                Button {
                    Task {
                        trying = true
                        face.set(.thinking)
                        let ok = await retry()
                        trying = false
                        face.set(ok ? .idle : .sad)
                        if ok { fixed = true; face.react(.success, for: 2.4); face.say("Phew.") } else { face.react(.error, for: 1.8) }
                    }
                } label: {
                    Text(trying ? "Trying…" : buttonTitle).font(.headline).frame(minWidth: 180).padding(.vertical, 14).padding(.horizontal, 20)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
                .background(RoundedRectangle(cornerRadius: 14).fill(tint))
                .disabled(trying)
                .padding(.top, 24)
            }
        }
        .padding(30)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { face.set(.sad) } }
    }
}
