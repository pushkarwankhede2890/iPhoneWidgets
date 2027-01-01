import AppIntents
import SwiftUI
import WidgetKit

enum CardSize: String, CaseIterable { case small, medium, large }

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

enum Palette {
    static let desk = Color(uiColor: UIColor { UIColor(Color(hex: $0.userInterfaceStyle == .dark ? 0x1A2280 : 0x3F51E0)) })
    static let deep = Color(hex: 0x2F3FC8)
    static let navy = Color(hex: 0x141B4D)
    static let red = Color(hex: 0xD92D3A)
    static let rule = Color(hex: 0xEF5A5F)
    static let line = Color(hex: 0xE9ECF8)
    static let grey = Color(hex: 0x6B7086)
    static let empty = Color(hex: 0xD5D9EC)
    static let flame = Color(hex: 0xF0862B)
}

/// The card is white paper in dark mode too: only the desk behind it changes.
struct CardView: View {
    let size: CardSize
    let entry: CardEntry

    var body: some View {
        VStack(spacing: size == .large ? 11 : 8) {
            if size == .large { StatusLine(entry: entry) }
            IndexCard(size: size, entry: entry)
            Pills(size: size, entry: entry)
        }
        .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, size == .large ? 16 : 12)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

/// On the blue, above the large card.
private struct StatusLine: View {
    let entry: CardEntry

    var body: some View {
        HStack(spacing: 5) {
            Flame(count: entry.streak, size: 14, text: .white)
            Text(entry.streak == 1 ? "day" : "days")
            Spacer(minLength: 4)
            Text("Level \(entry.tutor.level) of \(Tutor.topLevel)")
            Spacer(minLength: 4)
            Text(entry.refreshStatus)
        }
        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
    }
}

private struct Flame: View {
    let count: Int
    let size: CGFloat
    let text: Color

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill").foregroundStyle(Palette.flame)
            Text("\(count)").foregroundStyle(text)
        }
        .font(.system(size: size, weight: .bold))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Streak: \(count) days")
    }
}

// MARK: - The card

private struct IndexCard: View {
    @Environment(\.widgetRenderingMode) private var mode
    let size: CardSize
    let entry: CardEntry

    var body: some View {
        VStack(spacing: 0) {
            header.padding(.horizontal, side).padding(.top, size == .large ? 11 : 6).padding(.bottom, size == .large ? 7 : 4)
            Rectangle().fill(Palette.rule).frame(height: 1)
            content
                .padding(.horizontal, side).padding(.vertical, size == .large ? 10 : 2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { RuledLines(gap: size == .large ? 26 : 17) }
        }
        .foregroundStyle(Palette.navy)
        .background(Color.white.opacity(mode == .fullColor ? 1 : 0.12)) // a tinted Home Screen would hide text on solid white
        .clipShape(RoundedRectangle(cornerRadius: size == .large ? 16 : 12, style: .continuous))
    }

    private var side: CGFloat { size == .large ? 16 : size == .medium ? 12 : 9 }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 7) {
            // Small and medium have no other room for the word once the card is turned.
            if case .back(let card) = entry.face, size != .large {
                Text(card.word).font(.system(size: 14, weight: .bold)).layoutPriority(1)
                if size == .medium { Text(card.say).font(.system(size: 12)).minimumScaleFactor(0.5).foregroundStyle(Palette.grey) }
            } else {
                Text(title).font(.system(size: size == .small ? 11 : 13, weight: .semibold)).tracking(1).foregroundStyle(Palette.red)
            }
            Spacer(minLength: 0)
            if size == .medium {
                Flame(count: entry.streak, size: 12, text: Palette.navy)
                Dots(progress: entry.tutor.progress)
            } else if entry.tutor.current != nil, !(size == .small && entry.tutor.flipped) {
                Text(entry.count).font(.system(size: 10, weight: .semibold)).tracking(0.6).foregroundStyle(Palette.grey).fixedSize()
            }
        }
        .frame(height: 16)
    }

    private var title: String {
        if entry.tutor.isReviewing { return "REVIEW" }
        return size == .small ? "ENGLISH" : "ENGLISH VOCABULARY"
    }

    // MARK: Faces

    @ViewBuilder private var content: some View {
        switch entry.face {
        case .front(let card): front(card)
        case .back(let card): back(card)
        case .done: done
        case .newWords: message("New words are ready", "Tap to get today’s cards.")
        case .empty: message("No new words", entry.hasKey ? "The AI has not answered yet." : "Add your AI key in Edit Widget.")
        }
    }

    @ViewBuilder private func front(_ card: Card) -> some View {
        switch size {
        case .small:
            Text(card.word).font(.system(size: 27, weight: .semibold)).minimumScaleFactor(0.4)
        case .medium:
            VStack(spacing: 2) {
                Text("What does \(Text(card.word).fontWeight(.heavy)) mean?").font(.system(size: 20, weight: .semibold))
                note(9)
            }
        case .large:
            VStack(spacing: 4) {
                Spacer(minLength: 0)
                Text(card.word).font(.system(size: 48, weight: .semibold)).minimumScaleFactor(0.4)
                Text(card.say).font(.system(size: 17)).foregroundStyle(Palette.grey)
                Spacer(minLength: 0)
                note(11)
                Tiles(progress: entry.tutor.progress).padding(.top, 4)
            }
        }
    }

    @ViewBuilder private func note(_ font: CGFloat) -> some View {
        if let note = entry.note { Text(note).font(.system(size: font)).foregroundStyle(Palette.grey) }
    }

    @ViewBuilder private func back(_ card: Card) -> some View {
        let synonyms = "= " + card.synonyms.joined(separator: ", ")
        switch size {
        case .small:
            VStack(spacing: 0) {
                Text(card.meaning).font(.system(size: 13, weight: .bold)).lineLimit(3).multilineTextAlignment(.center)
                Text(card.say).font(.system(size: 10.5)).foregroundStyle(Palette.grey)
            }
        case .medium:
            VStack(alignment: .leading, spacing: 0) {
                Text(card.meaning).font(.system(size: 14, weight: .bold))
                HStack(spacing: 8) {
                    Text(card.hindi).font(.system(size: 12, weight: .medium)).layoutPriority(1)
                    Text(synonyms).font(.system(size: 11)).foregroundStyle(Palette.deep)
                }
                Text("“\(card.example)”").font(.system(size: 11)).italic()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .large:
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(card.word).font(.system(size: 25, weight: .semibold)).layoutPriority(1)
                    Text(card.say).font(.system(size: 14)).foregroundStyle(Palette.grey)
                }
                Text(card.meaning).font(.system(size: 17, weight: .bold)).lineLimit(2)
                Text(card.hindi).font(.system(size: 16, weight: .medium))
                Text("“\(card.example)”").font(.system(size: 14)).italic().lineLimit(2)
                Text(synonyms).font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.deep)
                Spacer(minLength: 0)
                Tiles(progress: entry.tutor.progress)
            }
        }
    }

    private var done: some View {
        VStack(spacing: size == .large ? 10 : 2) {
            Text("All \(entry.tutor.done.count) Done ✓")
                .font(.system(size: size == .large ? 30 : size == .medium ? 22 : 18, weight: .bold))
            if size == .large {
                VStack(spacing: 6) {
                    ForEach(entry.tutor.done, id: \.word) { card in
                        HStack {
                            Text(card.word).font(.system(size: 14, weight: .semibold)).layoutPriority(1)
                            Spacer(minLength: 8)
                            Text(card.hindi).font(.system(size: 13)).foregroundStyle(Palette.grey)
                        }
                    }
                }
            }
            if size == .small {
                HStack(spacing: 6) {
                    Flame(count: entry.streak, size: 12, text: Palette.navy)
                    Text("Level \(entry.tutor.level)").font(.system(size: 12)).foregroundStyle(Palette.grey)
                }
            } else {
                Text("Next: five words at level \(entry.tutor.level)")
                    .font(.system(size: size == .large ? 14 : 12)).foregroundStyle(Palette.grey)
            }
        }
    }

    private func message(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.system(size: size == .large ? 26 : size == .medium ? 20 : 15, weight: .semibold))
            Text(detail).font(.system(size: size == .large ? 14 : 11)).foregroundStyle(Palette.grey)
        }
        .lineLimit(size == .small ? 2 : 1).multilineTextAlignment(.center)
    }
}

private struct RuledLines: View {
    let gap: CGFloat

    var body: some View {
        GeometryReader { space in
            Path { path in
                for y in stride(from: gap, to: space.size.height, by: gap) {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: space.size.width, y: y))
                }
            }
            .stroke(Palette.line, lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}

/// Medium's header: one dot a card.
private struct Dots: View {
    let progress: (done: Int, total: Int)

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<progress.total, id: \.self) { i in
                Circle().fill(i < progress.done ? Palette.deep : Palette.empty)
                    .overlay { if i == progress.done { Circle().strokeBorder(Palette.deep, lineWidth: 1.5) } }
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(progress.done) of \(progress.total) learned")
    }
}

/// Large: numbered tiles, ticked once learned.
private struct Tiles: View {
    @Environment(\.widgetRenderingMode) private var mode
    let progress: (done: Int, total: Int)

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<progress.total, id: \.self) { i in
                let learned = i < progress.done, now = i == progress.done
                Text(learned ? "✓" : "\(i + 1)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(learned ? Color.white : now ? Palette.deep : Palette.grey)
                    .frame(maxWidth: .infinity).frame(height: 28)
                    .background((learned ? Palette.deep : Palette.empty).opacity(mode != .fullColor ? 0.25 : learned ? 1 : 0.5),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        if now { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Palette.deep, lineWidth: 1.5) }
                    }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(progress.done) of \(progress.total) learned")
    }
}

// MARK: - Buttons

private struct Pills: View {
    let size: CardSize
    let entry: CardEntry

    var body: some View {
        HStack(spacing: 8) {
            switch entry.face {
            case .front(let card):
                if size != .small { again(card) }
                Button(intent: FlipIntent(word: card.word)) { pill("Flip", .white) }
                if size != .small { Button(intent: GotItIntent(word: card.word)) { pill("Got it", .blue) } }
            case .back(let card):
                // Small swaps its one pill for these two, or it could never reach the next card.
                if size == .small {
                    Button(intent: AgainIntent(word: card.word)) { pill("↻", .blue).frame(width: height * 1.2) }
                        .accessibilityLabel("Again")
                } else {
                    again(card)
                    pill("Flip", .dim).accessibilityHidden(true)
                }
                Button(intent: GotItIntent(word: card.word)) { pill("Got it", .white) }
            case .done:
                Button(intent: ReviewIntent()) { pill("Review", .white) }
            case .newWords, .empty:
                Button(intent: NewWordsIntent()) { pill("Get new words", .white) }
            }
        }
        .buttonStyle(.plain)
    }

    private func again(_ card: Card) -> some View {
        Button(intent: AgainIntent(word: card.word)) { pill("Again", .blue) }.accessibilityHint("Shows this word again later")
    }

    private var height: CGFloat { size == .small ? 32 : size == .medium ? 36 : 42 }

    private func pill(_ text: String, _ style: Pill.Style) -> Pill {
        Pill(text: text, style: style, height: height, font: size == .large ? 16 : 14)
    }
}

private struct Pill: View {
    enum Style { case blue, white, dim }
    @Environment(\.widgetRenderingMode) private var mode
    let text: String
    let style: Style
    let height: CGFloat
    let font: CGFloat

    var body: some View {
        Text(text).font(.system(size: font, weight: .semibold))
            .foregroundStyle(style == .white ? Palette.deep : Color.white.opacity(style == .dim ? 0.55 : 1))
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity).frame(height: height)
            .background(fill, in: Capsule())
            .contentShape(Capsule())
    }

    private var fill: Color {
        switch style {
        case .blue: return mode == .fullColor ? Palette.deep : Color.white.opacity(0.15)
        case .white: return Color.white.opacity(mode == .fullColor ? 1 : 0.3)
        case .dim: return Color.white.opacity(0.14)
        }
    }
}
