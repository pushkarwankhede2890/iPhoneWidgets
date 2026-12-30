import AppIntents
import SwiftUI
import WidgetKit

enum GardenSize: String, CaseIterable { case small, medium, large, extraLarge }

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

enum Palette {
    static let panel = adaptive(0xF4F1E8, 0x1D231E)
    static let ink = adaptive(0x26302A, 0xF1EFE6)
    static let sage = adaptive(0x64826A, 0x93B49A)
    static let grey = adaptive(0x6E6E67, 0xA9ADA3)
    static let empty = adaptive(0xE4DCCB, 0x3A433B)
    static let done = Color(hex: 0x4A9A5B)
    static let button = Color(hex: 0x2D6A3E)
    static let wilted = Color(hex: 0x7D6E5D)
    static let pink = Color(hex: 0xF48FB1)

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { UIColor(Color(hex: $0.userInterfaceStyle == .dark ? dark : light)) })
    }
}

struct GardenView: View {
    let size: GardenSize
    let entry: GardenEntry

    var body: some View {
        GeometryReader { space in
            if size == .small {
                VStack(spacing: 0) {
                    SceneView(entry: entry).frame(height: space.size.height * 0.42)
                    SmallPanel(entry: entry)
                }
            } else {
                HStack(spacing: 0) {
                    SceneView(entry: entry).frame(width: space.size.width * 0.44)
                    if size == .medium {
                        MediumPanel(entry: entry)
                    } else {
                        TallPanel(entry: entry, xl: size == .extraLarge)
                    }
                }
            }
        }
        .foregroundStyle(Palette.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

// MARK: - Panels

private struct SmallPanel: View {
    let entry: GardenEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Garden.habit).font(.system(size: 14, weight: .semibold))
            Text(entry.progress).font(.system(size: 11)).foregroundStyle(Palette.grey)
            Spacer(minLength: 3)
            ActionButton(entry: entry, height: 30, font: 13)
        }
        .padding(.horizontal, 12).padding(.top, 7).padding(.bottom, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct MediumPanel: View {
    let entry: GardenEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Title(size: 9)
            Text(Garden.habit).font(.system(size: 17, weight: .semibold)).padding(.top, 3)
            Text(entry.progress).font(.system(size: 12)).foregroundStyle(Palette.grey).padding(.top, 1)
            Spacer(minLength: 4)
            WeekRow(entry: entry, letters: false)
            Spacer(minLength: 4)
            ActionButton(entry: entry, height: 34, font: 14)
        }
        .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 13)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct TallPanel: View {
    let entry: GardenEntry
    let xl: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Title(size: xl ? 10.5 : 10)
            Text(Garden.habit).font(.system(size: xl ? 20 : 18, weight: .semibold)).padding(.top, 5)
            Text(entry.progress).font(.system(size: xl ? 29 : 27, weight: .bold)).padding(.top, xl ? 14 : 10)
            Spacer(minLength: 6)
            WeekRow(entry: entry, letters: true)
            Spacer(minLength: 6)
            BloomRow(count: entry.garden.count)
            if xl {
                Spacer(minLength: 6)
                Milestones(entry: entry)
            }
            Spacer(minLength: 6)
            ActionButton(entry: entry, height: xl ? 48 : 44, font: 16)
        }
        .padding(.horizontal, 16).padding(.top, xl ? 22 : 18).padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Pieces

private struct Title: View {
    let size: CGFloat
    var body: some View {
        Text("HABIT GARDEN").font(.system(size: size, weight: .semibold)).tracking(1.8).foregroundStyle(Palette.sage)
    }
}

/// This week, one square a day.
private struct WeekRow: View {
    @Environment(\.widgetRenderingMode) private var mode
    let entry: GardenEntry
    let letters: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Day.week(of: entry.today), id: \.self) { day in
                let done = entry.garden.days.contains(day)
                VStack(spacing: 4) {
                    if letters {
                        Text(Day.letter(day)).font(.system(size: 10, weight: day == entry.today ? .bold : .regular))
                            .foregroundStyle(day == entry.today ? Palette.ink : Palette.grey)
                    }
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(done ? Palette.done : Palette.empty)
                        .opacity(done || mode == .fullColor ? 1 : 0.25)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true) // squares take their height from the width, never squeezed
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Done \(Day.week(of: entry.today).filter { entry.garden.days.contains($0) }.count) days this week")
    }
}

/// Fourteen dots from seed to bloom.
private struct BloomRow: View {
    @Environment(\.widgetRenderingMode) private var mode
    let count: Int

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 3) {
                ForEach(1...Garden.goal, id: \.self) { day in
                    Circle()
                        .fill(day > count ? Palette.empty : day == Garden.goal ? Palette.pink : Palette.done)
                        .opacity(day <= count || mode == .fullColor ? 1 : 0.25)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            HStack {
                Text("Seed")
                Spacer()
                Text("Bloom")
            }
            .font(.system(size: 10)).foregroundStyle(Palette.grey)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityHidden(true)
    }
}

private struct Milestones: View {
    let entry: GardenEntry

    var body: some View {
        VStack(spacing: 9) {
            ForEach(Milestone.all, id: \.day) { milestone in
                let reached = entry.garden.count >= milestone.day
                HStack(spacing: 7) {
                    Image(systemName: reached ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 12)).foregroundStyle(reached ? Palette.done : Palette.grey)
                    Text(milestone.name).font(.system(size: 13, weight: reached ? .semibold : .regular))
                    Spacer(minLength: 4)
                    Text(Day.label(entry.garden.date(ofDay: milestone.day, today: entry.today)))
                        .font(.system(size: 12)).foregroundStyle(Palette.grey)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct ActionButton: View {
    let entry: GardenEntry
    let height: CGFloat
    let font: CGFloat

    var body: some View {
        if entry.garden.bloomed {
            HStack(spacing: 6) {
                Button(intent: NewPlantIntent()) { ButtonFace(text: "New plant", color: Palette.button, height: height, font: font) }
                // On the day it blooms, today can still be undone.
                if entry.isDone {
                    Button(intent: ToggleDoneIntent()) {
                        ButtonFace(text: "✓", color: Palette.done, height: height, font: font).frame(width: height * 1.15)
                    }
                    .accessibilityLabel("Done for today")
                    .accessibilityHint("Undoes today")
                }
            }
            .buttonStyle(.plain)
        } else {
            Button(intent: ToggleDoneIntent()) { face }
                .buttonStyle(.plain)
                .accessibilityLabel(entry.isDone ? "Done for today" : "Done today")
                .accessibilityHint(entry.isDone ? "Undoes today" : entry.droops ? "Missed \(entry.missed) days. Revives your plant" : "")
        }
    }

    private var face: ButtonFace {
        if entry.isDone { return ButtonFace(text: "Done ✓", color: Palette.done, height: height, font: font) }
        if entry.droops {
            return ButtonFace(text: "Day \(entry.garden.count) · missed \(entry.missed)", color: Palette.wilted, height: height, font: font)
        }
        return ButtonFace(text: "Done today", color: Palette.button, height: height, font: font)
    }
}

private struct ButtonFace: View {
    @Environment(\.widgetRenderingMode) private var mode
    let text: String
    let color: Color
    let height: CGFloat
    let font: CGFloat

    var body: some View {
        Text(text).font(.system(size: font, weight: .semibold)).foregroundStyle(.white)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity).frame(height: height)
            .background(mode == .fullColor ? color : Color.white.opacity(0.2),
                        in: RoundedRectangle(cornerRadius: height * 0.36, style: .continuous))
            .contentShape(Rectangle())
    }
}
