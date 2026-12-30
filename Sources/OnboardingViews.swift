import SwiftUI

struct OnboardingView: View {
    @ObservedObject var model: Onboarding
    @ObservedObject private var core = AppCore.shared
    @State private var gaze = CGSize.zero

    private var pageID: Int { model.step.rawValue * 10 + (model.step == .intro ? model.beat : 0) }
    private var keys: String { core.shortcut.keycaps.joined() }

    private var background: Color {
        switch model.step {
        case .intro: [Nile.sand, Nile.lapis, Nile.papyrus][model.beat]
        case .permissions: Nile.terracotta
        case .shortcut: Nile.lapis
        case .capture, .inspect, .color: Nile.papyrus
        case .finale: Nile.sand
        }
    }
    private var onDark: Bool { background == Nile.lapis }
    private var text: Color { onDark ? Nile.papyrus : Nile.ink }

    var body: some View {
        ZStack {
            background
            VStack(alignment: .leading, spacing: 0) {
                page
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .id(pageID)
                    .transition(.asymmetric(
                        insertion: .offset(x: 36).combined(with: .opacity),
                        removal: .offset(x: -36).combined(with: .opacity)))
                GlyphBand(color: text.opacity(0.85))
                    .padding(.bottom, 16)
                footer
            }
            .padding(EdgeInsets(top: 42, leading: 44, bottom: 24, trailing: 44))
        }
        .foregroundStyle(text)
        .frame(width: Onboarding.windowSize.width, height: Onboarding.windowSize.height)
        .animation(.spring(duration: 0.5, bounce: 0.15), value: pageID)
        .onContinuousHover { phase in
            guard case .active(let point) = phase else { return }
            gaze = CGSize(
                width: max(-1, min(1, (point.x - Onboarding.windowSize.width / 2) / 300)),
                height: max(-1, min(1, (point.y - Onboarding.windowSize.height / 2) / 220)))
        }
        .ignoresSafeArea()
    }

    @ViewBuilder private var page: some View {
        switch model.step {
        case .intro:
            switch model.beat {
            case 0: storyGuards
            case 1: storyBastet
            default: storyToday
            }
        case .permissions: permissions
        case .shortcut: shortcut
        case .capture:
            level(
                number: 1, name: "Capture", title: "Catch\nsomething.",
                brief: "Press \(keys). Move over the wall until a tile lights up, then click it.",
                reward: "Caught. It is on your clipboard, so paste it anywhere with ⌘V.")
        case .inspect:
            level(
                number: 2, name: "Inspect", title: "Measure\nthe gap.",
                brief: "Press \(keys) and rest on one tile. Hold ⌥ and slide to its neighbour. Press Esc once you have read the number.",
                reward: "Measured. Hold ⌥ over anything on screen to read its spacing.")
        case .color:
            level(
                number: 3, name: "Color", title: "Steal\nthe gold.",
                brief: "Press \(keys), then right-click the cat's eye.",
                reward: "Stolen. The hex value is on your clipboard.")
        case .finale: finale
        }
    }

    // MARK: Story

    private func kicker(_ text: String) -> some View {
        Text(text)
            .font(Nile.mono(12, .bold))
            .tracking(2)
            .textCase(.uppercase)
            .opacity(0.75)
            .padding(.bottom, 10)
    }

    private func copy(_ text: String, width: CGFloat = 300) -> some View {
        Text(text)
            .font(Nile.mono(13.5))
            .lineSpacing(5)
            .frame(width: width, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var storyGuards: some View {
        VStack(alignment: .leading, spacing: 0) {
            kicker("A short history of watching")
            Text("Egypt put cats\nin charge.").font(Nile.display(68)).lineSpacing(-6)
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 0) {
                copy("Four thousand years ago, cats guarded the grain along the Nile. Mice, snakes, thieves: nothing got past them.", width: 270)
                Spacer(minLength: 20)
                ZStack(alignment: .topTrailing) {
                    Sun(disk: Nile.terracotta).frame(width: 150).offset(x: 34, y: -96)
                    HStack(spacing: 14) {
                        ForEach(0..<4, id: \.self) { index in
                            CatMark(open: [1, 0.45, 1, 0.12][index], gaze: gaze)
                                .padding(14)
                                .frame(width: 106, height: 106)
                                .sticker([Nile.terracotta, Nile.lapis, Nile.papyrus, Nile.lapis][index], radius: 24)
                                .rotationEffect(.degrees([-3, 2, -1, 3][index]))
                                .offset(y: [0, -18, 6, -10][index])
                        }
                    }
                }
            }
            .padding(.bottom, 26)
        }
    }

    private var storyBastet: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                kicker("Around 2000 BC")
                Text("They called\nher Bastet.").font(Nile.display(68)).lineSpacing(-6)
                Spacer(minLength: 0)
                copy("A goddess with the head of a cat, named the Eye of Ra. She watched over the house, and nothing in it escaped her.")
                    .padding(.bottom, 26)
            }
            Spacer(minLength: 0)
            ZStack {
                Sun(disk: Nile.sand, rays: 16, ray: Nile.papyrus).frame(width: 380)
                CatMark(gaze: gaze).frame(width: 168).offset(y: 4)
            }
            .offset(x: 30, y: 36)
        }
    }

    private var storyToday: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                kicker("Today")
                Text("Now the eye\nwatches\nyour screen.").font(Nile.display(60)).lineSpacing(-6)
                Spacer(minLength: 0)
                copy("CaptureCat sees every button, panel and pixel. Point at one, and it is yours.")
                    .padding(.bottom, 26)
            }
            Spacer(minLength: 0)
            ZStack(alignment: .topLeading) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 230, height: 230)
                    .padding(14)
                    .overlay {
                        Rectangle().stroke(Nile.lapis, lineWidth: Nile.line)
                        ForEach(0..<4, id: \.self) { corner in
                            Rectangle()
                                .fill(Nile.papyrus)
                                .overlay(Rectangle().stroke(Nile.lapis, lineWidth: 2.5))
                                .frame(width: 11, height: 11)
                                .frame(
                                    maxWidth: .infinity, maxHeight: .infinity,
                                    alignment: [.topLeading, .topTrailing, .bottomLeading, .bottomTrailing][corner])
                                .offset(x: corner % 2 == 0 ? -5.5 : 5.5, y: corner < 2 ? -5.5 : 5.5)
                        }
                    }
                Text("258 × 258")
                    .font(Nile.mono(11, .bold))
                    .foregroundStyle(Nile.papyrus)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Nile.lapis, in: Capsule())
                    .offset(y: -30)
                Image(systemName: "cursorarrow")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Nile.ink)
                    .offset(x: 236, y: 226)
            }
            .padding(.top, 70)
            .padding(.trailing, 46)
        }
    }

    // MARK: Permissions

    private var permissions: some View {
        VStack(alignment: .leading, spacing: 0) {
            kicker("The cat's senses")
            Text("Give it eyes\nand paws.").font(Nile.display(58)).lineSpacing(-6)
            Text("Nothing the cat sees leaves your Mac.")
                .font(Nile.mono(13.5))
                .padding(.top, 10)
            Spacer(minLength: 0)
            HStack(spacing: 22) {
                permissionCard(
                    .screenRecording, name: "Eyes", title: "Screen Recording",
                    detail: "Lets the cat see the screen, so it can capture it."
                ) {
                    ZStack {
                        CatEyeShape().fill(Nile.gold)
                        CatEyeShape().stroke(Nile.ink, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                        CatPupilShape(gaze: gaze).fill(Nile.ink)
                    }
                }
                permissionCard(
                    .accessibility, name: "Paws", title: "Accessibility",
                    detail: "Finds the element under your pointer and keeps clicks from reaching the app below."
                ) { Paw() }
            }
            .padding(.bottom, 28)
        }
    }

    private func permissionCard<Art: View>(
        _ permission: Onboarding.Permission, name: String, title: String, detail: String, @ViewBuilder art: () -> Art
    ) -> some View {
        let allowed = model.showsAllowed(permission)
        let guiding = model.guiding == permission
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(name).font(Nile.mono(11, .bold)).tracking(2).textCase(.uppercase).opacity(0.6)
                    Text(title).font(.system(size: 24, weight: .heavy, design: .serif))
                }
                Spacer()
                art().frame(width: 62, height: 62)
            }
            Text(detail)
                .font(Nile.mono(12))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            Spacer(minLength: 8)
            HStack {
                if guiding {
                    Text(model.granted(permission)
                        ? "Try the drag, then click back here."
                        : "Drag CaptureCat into the list.")
                        .font(Nile.mono(12, .bold))
                } else if allowed {
                    Text("Allowed")
                        .font(Nile.mono(13, .bold))
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(Nile.reed)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Nile.reed, lineWidth: Nile.line))
                        .rotationEffect(.degrees(-5))
                        .transition(.scale(scale: 1.8).combined(with: .opacity))
                } else {
                    Button("Allow") { model.guide(permission) }
                        .buttonStyle(PillButtonStyle(fill: Nile.sand, text: Nile.ink))
                    if model.granted(permission) {
                        Text("Already on. Try the drag anyway.")
                            .font(Nile.mono(11))
                            .opacity(0.65)
                            .padding(.leading, 8)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(height: 46)
        }
        .foregroundStyle(Nile.ink)
        .padding(20)
        .frame(maxWidth: .infinity)
        .frame(height: 216)
        .sticker(Nile.papyrus, radius: 22, shadow: 7)
        .animation(.spring(duration: 0.4, bounce: 0.4), value: allowed)
    }

    // MARK: Shortcut

    private var shortcut: some View {
        VStack(alignment: .leading, spacing: 0) {
            kicker("The summon key")
            HStack(alignment: .top) {
                Text(model.summoned ? "The cat\nheard you." : "Call the cat\nfrom anywhere.")
                    .font(Nile.display(58))
                    .lineSpacing(-6)
                Spacer(minLength: 0)
                CatMark(outline: Nile.papyrus, open: model.summoned ? 1 : 0.05, gaze: gaze)
                    .frame(width: 170)
                    .rotationEffect(.degrees(model.summoned ? 0 : -8))
                    .offset(x: 6, y: -14)
                    .animation(.spring(duration: 0.6, bounce: 0.5), value: model.summoned)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 16) {
                if model.recording {
                    KeyTile(text: "…", size: 112)
                } else {
                    ForEach(Array(core.shortcut.keycaps.enumerated()), id: \.offset) { key in
                        KeyTile(text: key.element, size: 112, lit: model.summoned)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(shortcutHint)
                        .font(Nile.mono(13.5, core.conflict ? .bold : .medium))
                        .lineSpacing(4)
                        .foregroundStyle(core.conflict && !model.recording ? Nile.sand : Nile.papyrus)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(model.recording ? "Cancel" : "Record a new one") { model.toggleRecording() }
                        .buttonStyle(PillButtonStyle(fill: Nile.papyrus, text: Nile.ink))
                }
                .padding(.leading, 14)
                .padding(.bottom, 4)
                Spacer(minLength: 0)
            }
            .animation(.spring(duration: 0.3, bounce: 0.4), value: model.summoned)
            .padding(.bottom, 30)
        }
    }

    private var shortcutHint: String {
        if model.recording { return "Press a key together with ⌃, ⌥, ⇧ or ⌘.\nEsc keeps the current one." }
        if core.conflict { return "Another app already owns this shortcut.\nRecord a different one." }
        if model.summoned { return "That is all it takes, in any app.\nKeep it, or record another." }
        return "This is your shortcut.\nPress it now to wake the cat."
    }

    // MARK: Levels

    private func level(number: Int, name: String, title: String, brief: String, reward: String) -> some View {
        HStack(alignment: .top, spacing: 36) {
            VStack(alignment: .leading, spacing: 0) {
                kicker("Level \(number) of 3 · \(name)")
                Text(title).font(Nile.display(48)).lineSpacing(-6).fixedSize()
                copy(brief, width: 296).padding(.top, 14)
                Spacer(minLength: 0)
                if model.levelDone {
                    HStack(alignment: .top, spacing: 10) {
                        if let hex = model.stolenHex {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(hex: hex) ?? Nile.gold)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Nile.ink, lineWidth: Nile.line))
                                .frame(width: 44, height: 44)
                        } else {
                            Image(systemName: "checkmark")
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(Nile.papyrus)
                                .frame(width: 44, height: 44)
                                .background(Nile.reed, in: Circle())
                                .overlay(Circle().stroke(Nile.ink, lineWidth: Nile.line))
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            if let hex = model.stolenHex { Text(hex).font(Nile.mono(16, .bold)) }
                            Text(reward).font(Nile.mono(12, .semibold)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(width: 296, alignment: .leading)
                    .padding(.bottom, 24)
                    .transition(.scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
                }
            }
            .frame(width: 296, alignment: .leading)
            .animation(.spring(duration: 0.45, bounce: 0.45), value: model.levelDone)
            wall
        }
    }

    /// The playground. Each tile reports its frame so the real capture overlay can pick it out.
    private var wall: some View {
        VStack(spacing: 24) {
            HStack(spacing: 24) {
                tile("scarab", Nile.terracotta) { Scarab().frame(width: 112) }
                tile("sun", Nile.lapis) { Sun(disk: Nile.sand, ray: Nile.papyrus).frame(width: 132) }
            }
            HStack(spacing: 24) {
                tile("pyramid", Nile.papyrus) { Pyramid().frame(width: 132, height: 100) }
                tile("cat", Nile.ink) {
                    CatMark(head: Color(white: 0.26), gaze: gaze).frame(width: 124)
                }
            }
        }
        .padding(24)
        .sticker(Nile.sand, radius: 26, shadow: 7)
        .track("wall", in: model)
    }

    private func tile<Art: View>(_ id: String, _ fill: Color, @ViewBuilder art: () -> Art) -> some View {
        art()
            .frame(width: 186, height: 160)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(fill)
                RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Nile.ink, lineWidth: Nile.line)
            }
            .track(id, in: model)
    }

    // MARK: Finale

    private var finale: some View {
        VStack(alignment: .leading, spacing: 0) {
            kicker("Setup complete")
            HStack(alignment: .top) {
                Text("The cat\nis yours.").font(Nile.display(68)).lineSpacing(-6)
                Spacer(minLength: 0)
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 190, height: 190)
                    .rotationEffect(.degrees(6))
                    .offset(x: 10, y: -24)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 18) {
                stamp(keys, "Capture", Nile.terracotta, -4)
                stamp("⌥", "Inspect", Nile.lapis, 3)
                stamp("#", "Color", Nile.papyrus, -2)
                copy("CaptureCat lives in the menu bar. Replay this from Settings whenever you like.", width: 250)
                    .padding(.leading, 14)
                    .padding(.bottom, 6)
            }
            .padding(.bottom, 30)
        }
    }

    private func stamp(_ glyph: String, _ name: String, _ fill: Color, _ tilt: Double) -> some View {
        VStack(spacing: 2) {
            Text(glyph).font(.system(size: 30, weight: .black, design: .rounded)).minimumScaleFactor(0.5).lineLimit(1)
            Text(name).font(Nile.mono(11, .bold)).tracking(1.5).textCase(.uppercase)
        }
        .foregroundStyle(fill == Nile.papyrus ? Nile.ink : Nile.papyrus)
        .padding(.horizontal, 10)
        .frame(width: 124, height: 92)
        .sticker(fill, radius: 18)
        .rotationEffect(.degrees(tilt))
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 14) {
            if model.guided {
                HStack(spacing: 5) {
                    ForEach(0..<5, id: \.self) { index in
                        Capsule()
                            .fill(index <= model.step.chapter ? text : text.opacity(0.22))
                            .frame(width: index == model.step.chapter ? 30 : 14, height: 6)
                    }
                }
                .animation(.spring(duration: 0.4), value: model.step.chapter)
                .accessibilityHidden(true)
            }
            Spacer()
            if let secondary {
                Button(secondary.title, action: secondary.action)
                    .buttonStyle(.plain)
                    .font(Nile.mono(12, .bold))
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .opacity(0.7)
                    .padding(.trailing, 6)
            }
            Button(primaryTitle) { model.advance() }
                .buttonStyle(PillButtonStyle(fill: onDark ? Nile.sand : Nile.ink, text: onDark ? Nile.ink : Nile.papyrus))
                .keyboardShortcut(.defaultAction)
                .disabled(!canAdvance)
        }
        .frame(height: 46)
    }

    private var secondary: (title: String, action: () -> Void)? {
        switch model.step {
        case .intro: model.beat > 0 ? ("Back", { model.back() }) : nil
        case .permissions: ("Not now", { model.close() })
        case .shortcut, .capture, .inspect, .color: canAdvance ? nil : ("Skip", { model.advance() })
        case .finale: nil
        }
    }

    private var primaryTitle: String {
        switch model.step {
        case .intro: model.beat < Onboarding.storyBeats - 1 ? "Next" : "Begin setup"
        case .permissions: model.guided ? "Continue" : "Done"
        case .shortcut: "Continue"
        case .capture, .inspect: "Next level"
        case .color: "Finish"
        case .finale: "Done"
        }
    }

    private var canAdvance: Bool {
        switch model.step {
        case .intro, .finale: true
        case .permissions: model.permissionsGranted
        case .shortcut: model.summoned && !core.conflict && !model.recording
        case .capture, .inspect, .color: model.levelDone
        }
    }
}

/// The hint strip that floats outside the window during a level.
struct OnboardingCoachView: View {
    @ObservedObject var model: Onboarding
    @ObservedObject private var core = AppCore.shared

    private var steps: [String] {
        let keys = core.shortcut.keycaps.joined()
        switch model.step {
        case .capture: return ["Press \(keys)", "Hover a tile", "Click it"]
        case .inspect: return ["Press \(keys)", "Rest on a tile", "Hold ⌥ and slide", "Esc"]
        case .color: return ["Press \(keys)", "Right-click the gold eye"]
        default: return []
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            CatMark(head: Color(white: 0.3), open: model.levelDone ? 1 : 0.5)
                .frame(width: 30, height: 30)
                .padding(.trailing, 2)
            ForEach(Array(steps.enumerated()), id: \.offset) { step in
                let done = step.offset < model.coachTick
                HStack(spacing: 6) {
                    Text(done ? "✓" : "\(step.offset + 1)").font(Nile.mono(11, .bold)).opacity(done ? 1 : 0.6)
                    Text(step.element).font(Nile.mono(12, .bold))
                }
                .foregroundStyle(done ? Nile.ink : Nile.papyrus)
                .padding(.horizontal, 11)
                .frame(height: 30)
                .background(done ? Nile.gold : Color.white.opacity(0.1), in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 50)
        .background(Nile.ink, in: Pill())
        .overlay(Pill().strokeBorder(Nile.papyrus.opacity(0.9), lineWidth: 2))
        .padding(6)
        .fixedSize()
        .animation(.spring(duration: 0.3, bounce: 0.4), value: model.coachTick)
    }
}

/// The fullscreen opening.
struct OnboardingCurtainView: View {
    let dismiss: () -> Void
    @State private var open: CGFloat = 0.03
    @State private var shown = false

    var body: some View {
        ZStack {
            Nile.sand
            VStack(spacing: 18) {
                CatMark(open: open).frame(width: 280, height: 280)
                Text("CaptureCat")
                    .font(Nile.display(96))
                    .foregroundStyle(Nile.ink)
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown ? 0 : 18)
                GlyphBand().frame(width: 520).opacity(shown ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: dismiss)
        .onAppear {
            withAnimation(.spring(duration: 0.9, bounce: 0.4).delay(0.35)) { open = 1 }
            withAnimation(.easeOut(duration: 0.6).delay(0.9)) { shown = true }
        }
    }
}

private extension View {
    /// Reports this view's frame in the window to the playground registry.
    func track(_ id: String, in model: Onboarding) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { model.tiles[id] = $0 }
    }
}

private extension Color {
    init?(hex: String) {
        let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        guard digits.count == 6, let value = Int(digits, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255)
    }
}
