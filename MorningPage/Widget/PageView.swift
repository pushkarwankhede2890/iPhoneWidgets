import AppIntents
import SwiftUI
import WidgetKit

enum PageSize: String, CaseIterable { case small, medium, large, extraLarge }

enum Palette {
    static let paper = adaptive(0xF4EFE2, 0x1B1712)
    static let ink = adaptive(0x1A1A1A, 0xF2EBDC)
    static let grey = adaptive(0x5C574E, 0xB9B0A0)
    static let red = adaptive(0xC8361F, 0xF0694C)
    static let gold = Color(uiColor: rgb(0xF2C14E))
    static let band = Color(uiColor: UIColor { rgb(0xF2C14E).withAlphaComponent($0.userInterfaceStyle == .dark ? 0.14 : 0.26) })
    static let strip = Color(uiColor: rgb(0x141414))
    static let stripText = Color(uiColor: rgb(0xEFE9DB))

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? rgb(dark) : rgb(light) })
    }
    private static func rgb(_ v: UInt32) -> UIColor {
        UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
}

private func serif(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .serif) }

struct PageView: View {
    let size: PageSize
    let entry: PageEntry

    var body: some View {
        Group {
            switch size {
            case .small: SmallPage(entry: entry)
            case .medium: MediumPage(entry: entry)
            case .large: FullPage(entry: entry, xl: false)
            case .extraLarge: FullPage(entry: entry, xl: true)
            }
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Small and medium: one story at a time

private struct SmallPage: View {
    let entry: PageEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("The Morning Page").font(serif(14)).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
            DoubleRule().padding(.top, 3)
            if let story = entry.story {
                StoryLink(story: story) {
                    Text(story.headline).font(serif(14, .semibold)).lineLimit(5).minimumScaleFactor(0.75)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(.horizontal, 6).padding(.vertical, 4)
                        .background(story.section == .ai ? Palette.band : .clear)
                }
                .padding(.top, 5)
                HStack(spacing: 0) {
                    TurnButton(step: -1)
                    TurnButton(step: 1)
                    Spacer()
                    RefreshButton(failed: entry.lastTryFailed)
                }
            } else {
                QuietMessage(entry: entry, size: 12).frame(maxHeight: .infinity)
                RefreshButton(failed: entry.lastTryFailed).frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 5)
    }
}

private struct MediumPage: View {
    let entry: PageEntry

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("The Morning Page").font(serif(19)).lineLimit(1)
                Spacer()
                if entry.story != nil {
                    TurnButton(step: -1)
                    TurnButton(step: 1)
                }
                RefreshButton(failed: entry.lastTryFailed)
            }
            DoubleRule()
            if let story = entry.story {
                StoryLink(story: story) {
                    StoryBlock(story: story, hasKey: entry.hasKey, why: "Why it matters:",
                               headline: 15, headlineLines: 2, reason: 11.5, reasonLines: 3)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(.horizontal, 8).padding(.vertical, 5)
                        .background(story.section == .ai ? Palette.band : .clear)
                }
                .padding(.top, 6)
            } else {
                QuietMessage(entry: entry, size: 14).frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 12)
    }
}

// MARK: - Large and extra large: the whole page

private struct FullPage: View {
    let entry: PageEntry
    let xl: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("The Morning Page").font(serif(xl ? 30 : 26)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 28)
                    .overlay(alignment: .trailing) { RefreshButton(failed: entry.lastTryFailed) }
                DoubleRule().padding(.top, 2)
                if let edition = entry.edition {
                    Text(Schedule.dateline(edition.printedAt,
                                           middle: entry.lastTryFailed ? "COULDN’T REFRESH" : "AN EDITION OF ONE"))
                        .font(.system(size: xl ? 10.5 : 9, weight: .medium)).tracking(1)
                        .foregroundStyle(Palette.grey).lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.vertical, xl ? 7 : 4)
                    Hairline()
                    lead(edition).padding(.vertical, xl ? 12 : 6)
                    Hairline()
                    columns(edition).padding(.top, xl ? 12 : 6)
                } else {
                    QuietMessage(entry: entry, size: xl ? 19 : 16).frame(maxHeight: .infinity)
                }
            }
            .padding(.horizontal, 14).padding(.top, xl ? 14 : 9).padding(.bottom, 6)
            .frame(maxHeight: .infinity, alignment: .top)
            Strip(date: entry.date, xl: xl)
        }
    }

    @ViewBuilder private func lead(_ edition: Edition) -> some View {
        Group {
            if let story = edition.story(.ai) {
                StoryLink(story: story) {
                    StoryBlock(story: story, hasKey: entry.hasKey, why: "Why it matters:",
                               headline: xl ? 22 : 17, headlineLines: xl ? 3 : 2, reason: xl ? 15 : 12, reasonLines: xl ? 4 : 3)
                }
            } else {
                Missing(section: .ai)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, xl ? 12 : 7)
        .background(Palette.band)
        .layoutPriority(1)
    }

    private func columns(_ edition: Edition) -> some View {
        HStack(alignment: .top, spacing: 10) {
            column(edition, .cricket)
            Rectangle().fill(Palette.ink.opacity(0.35)).frame(width: 0.75)
            column(edition, .markets)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func columnStory(_ story: Story, lines: Int) -> some View {
        StoryLink(story: story) {
            StoryBlock(story: story, hasKey: entry.hasKey, why: "Why:", headline: xl ? 16.5 : 13, headlineLines: lines,
                       reason: xl ? 13 : 10.5, reasonLines: xl ? 5 : 4)
        }
    }

    @ViewBuilder private func column(_ edition: Edition, _ section: Section) -> some View {
        Group {
            if let story = edition.story(section) {
                // As many headline lines as this iPhone has room for, so the reason is never cut off.
                ViewThatFits(in: .vertical) {
                    columnStory(story, lines: xl ? 6 : 4)
                    columnStory(story, lines: xl ? 5 : 3)
                    columnStory(story, lines: xl ? 4 : 2)
                    columnStory(story, lines: xl ? 3 : 1)
                }
            } else {
                Missing(section: section)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The dark strip at the foot. It only ever states the next edition.
private struct Strip: View {
    @Environment(\.widgetRenderingMode) private var mode
    let date: Date
    let xl: Bool

    private var next: Date { Schedule.next(after: date) }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 8) {
                Text("TODAY").font(.system(size: xl ? 12 : 10.5, weight: .bold)).tracking(1.4)
                    .foregroundStyle(Palette.gold)
                Text("Next edition 6:00 AM").font(.system(size: xl ? 13 : 12)).foregroundStyle(Palette.stripText)
                    .minimumScaleFactor(0.8).layoutPriority(1)
                Spacer(minLength: 4)
                if xl {
                    if Schedule.isNight(date) {
                        Image(systemName: "moon.fill").font(.system(size: 13)).foregroundStyle(Palette.gold)
                            .accessibilityLabel("Night")
                    }
                    Text(timerInterval: date...next, countsDown: true)
                        .font(.system(size: 14, weight: .semibold).monospacedDigit())
                        .foregroundStyle(Palette.stripText)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 68, alignment: .trailing)
                }
            }
            if xl {
                ProgressView(timerInterval: Schedule.last(before: date)...next, countsDown: false,
                             label: { EmptyView() }, currentValueLabel: { EmptyView() })
                    .progressViewStyle(.linear)
                    .tint(Palette.gold)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 18).padding(.top, xl ? 13 : 8).padding(.bottom, xl ? 17 : 11)
        // Tinted and clear Home Screens flatten colours to white, so the strip turns translucent there.
        .background(mode == .fullColor ? Palette.strip : Color.white.opacity(0.15))
        .overlay(alignment: .top) { Rectangle().fill(Palette.gold.opacity(0.35)).frame(height: 0.5) }
    }
}

// MARK: - Pieces

private struct StoryBlock: View {
    let story: Story
    let hasKey: Bool
    let why: String
    let headline: CGFloat
    let headlineLines: Int
    let reason: CGFloat
    let reasonLines: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(story.section.label).font(.system(size: max(9, reason - 2), weight: .bold)).tracking(1.2)
                .foregroundStyle(Palette.red)
            Text(story.headline).font(serif(headline)).lineLimit(headlineLines).minimumScaleFactor(0.78)
                .fixedSize(horizontal: false, vertical: true)
            reasonText.font(.system(size: reason)).lineLimit(reasonLines).minimumScaleFactor(0.85)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Dimming(on: story.section == .cricket))
    }

    private var reasonText: Text {
        guard let line = story.why else {
            return Text(hasKey ? "No reason came back. Tap refresh to try again." : "Hold, Edit Widget, add your AI key.")
                .italic().foregroundStyle(Palette.grey)
        }
        let label = Text(why).bold().foregroundStyle(Palette.red)
        return Text("\(label) \(Text(line).foregroundStyle(Palette.grey))")
    }
}

private struct Dimming: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View { if on { content.invalidatableContent() } else { content } }
}

private struct Missing: View {
    let section: Section
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(section.label).font(.system(size: 9, weight: .bold)).tracking(1.2).foregroundStyle(Palette.red)
            Text("No story reached us for this edition.").font(.system(size: 12)).italic().foregroundStyle(Palette.grey)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct QuietMessage: View {
    let entry: PageEntry
    let size: CGFloat

    var body: some View {
        VStack(spacing: 5) {
            Text(entry.lastTryFailed ? "The news couldn’t be reached." : "The presses are quiet.")
                .font(serif(size, .semibold))
            Text(entry.hasKey ? "First edition at 6:00 AM." : "Hold, Edit Widget, add your AI key.")
                .font(.system(size: size * 0.78)).foregroundStyle(Palette.grey)
        }
        .multilineTextAlignment(.center).minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
    }
}

private struct StoryLink<Content: View>: View {
    let story: Story
    @ViewBuilder let content: Content

    var body: some View {
        // Experiment: lead = link, cricket = link with dimming, markets = button.
        if story.section == .markets {
            Button(intent: OpenStoryIntent(link: story.link)) { content.contentShape(Rectangle()) }.buttonStyle(.plain)
        } else {
            Link(destination: story.tapURL!) { content }
        }
    }
}

private struct DoubleRule: View {
    var body: some View {
        VStack(spacing: 1.5) {
            Rectangle().frame(height: 2.5)
            Rectangle().frame(height: 0.75)
        }
        .foregroundStyle(Palette.ink)
    }
}

private struct Hairline: View {
    var body: some View { Rectangle().fill(Palette.ink.opacity(0.35)).frame(height: 0.5) }
}

private struct RefreshButton: View {
    let failed: Bool
    var body: some View {
        Button(intent: RefreshIntent()) {
            Glyph(name: failed ? "exclamationmark.arrow.circlepath" : "arrow.clockwise")
        }
        .buttonStyle(.plain)
        .accessibilityLabel(failed ? "Refresh failed. Try again" : "New edition")
    }
}

private struct TurnButton: View {
    let step: Int
    var body: some View {
        Button(intent: TurnPageIntent(step: step)) { Glyph(name: step < 0 ? "chevron.left" : "chevron.right") }
            .buttonStyle(.plain)
            .accessibilityLabel(step < 0 ? "Previous story" : "Next story")
    }
}

private struct Glyph: View {
    let name: String
    var body: some View {
        Image(systemName: name).font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.grey)
            .frame(width: 32, height: 28).contentShape(Rectangle())
    }
}
