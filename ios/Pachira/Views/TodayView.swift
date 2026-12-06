import SwiftUI
import UIKit

/// 「チェック」: 日付 → この7日(日を選ぶ) → その日の2つ。
/// 帯で選んだ日の記録を、すぐ下の札で付ける。ふだんは「きょう」が選ばれている。
struct TodayView: View {
    @Environment(LogStore.self) private var store
    @State private var now = Date()
    /// 帯で選んだ日。nil ならきょう
    @State private var picked: String?

    private var todayKey: String { DayKey.key(for: now) }
    private var key: String { picked ?? todayKey }
    private var day: Date { DayKey.date(from: key) ?? now }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                AppHeader()
                dateHeading
                    .padding(.top, 14)
                WeekStrip(today: now, selected: key) { k in
                    withAnimation(.easeInOut(duration: 0.2)) { picked = k == todayKey ? nil : k }
                }
                .padding(.top, 18)
                VStack(spacing: 12) {
                    ForEach(WateringKind.allCases) { kind in
                        let done = store.entry(for: key).value(kind)
                        RecordPill(kind: kind, done: done) { store.set(kind, !done, on: key) }
                            .id("\(key)-\(kind.rawValue)")
                            .transition(.opacity)
                    }
                }
                .padding(.top, 28)
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.sync() }
        .background(Theme.bg.ignoresSafeArea())
        // 日付が変わったら「きょう」に戻す
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in now = Date(); picked = nil }
        // 開き直した時・ほかのタブへ移った時も、きょうに戻す(違う日に付けてしまわないように)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            now = Date(); picked = nil
        }
        .onDisappear { picked = nil }
    }

    // 見出し: 選んだ日を大きく、曜日を小さく
    private var dateHeading: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(DayKey.calendar.component(.month, from: day))月\(DayKey.calendar.component(.day, from: day))日")
                .font(.maru(40, bold: true, relativeTo: .largeTitle))
                .foregroundStyle(Theme.text)
                .contentTransition(.numericText())
            Text(day.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "ja_JP"))))
                .font(.maru(14, bold: false, relativeTo: .subheadline))
                .foregroundStyle(Theme.textMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottomTrailing) {
            if picked != nil {
                Button("きょうへ") { withAnimation(.easeInOut(duration: 0.2)) { picked = nil } }
                    .font(.maru(13, relativeTo: .caption))
                    .foregroundStyle(Theme.green600)
                    .frame(minWidth: 44, minHeight: 44)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 6)
    }
}

/// この7日。押した日が選ばれ、下の札がその日の記録になる
private struct WeekStrip: View {
    @Environment(LogStore.self) private var store
    let today: Date
    let selected: String
    let onSelect: (String) -> Void

    var body: some View {
        let cal = DayKey.calendar
        let days = (0..<7).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { d in
                let k = DayKey.key(for: d)
                let e = store.entry(for: k)
                let isToday = cal.isDate(d, inSameDayAs: today)
                let isSelected = k == selected
                Button { onSelect(k) } label: {
                VStack(spacing: 6) {
                    Text(d.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "ja_JP"))))
                        .font(.maru(11, bold: false, relativeTo: .caption2))
                        .foregroundStyle(Theme.textMuted)
                    // きょうは緑の字。選んだ日は濃い丸
                    Text("\(cal.component(.day, from: d))")
                        .font(.maru(14, bold: isSelected || isToday, relativeTo: .footnote))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? .white : isToday ? Theme.green600 : Theme.text)
                        .padding(4)
                        .frame(minWidth: 32, minHeight: 32)
                        .background { if isSelected { Circle().fill(Theme.text) } }
                    HStack(spacing: 2) {
                        if e.mist { KindIcon(kind: .mist, size: 10) }
                        if e.soil { KindIcon(kind: .soil, size: 10) }
                    }
                    .foregroundStyle(Theme.green500)
                    .frame(height: 12)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label(d, e, isToday: isToday))
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private func label(_ d: Date, _ e: WateringEntry, isToday: Bool) -> String {
        var parts = [DayKey.short(d)]
        if isToday { parts.append("きょう") }
        if e.mist { parts.append("葉水済み") }
        if e.soil { parts.append("土への水やり済み") }
        return parts.joined(separator: "、")
    }
}

/// 記録の札: まだは細い枠と空の輪、済みは札ごと緑で満たして印を出す。押すたびに入れ替わる
struct RecordPill: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let kind: WateringKind
    let done: Bool
    var height: CGFloat = 84
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                KindIcon(kind: kind, size: 22)
                    .foregroundStyle(done ? .white : Theme.green500)
                    .frame(width: 30)
                Text(kind.title)
                    .font(.maru(20, bold: false, relativeTo: .title3))
                    .foregroundStyle(done ? .white : Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                ZStack {
                    Circle()
                        .strokeBorder(Theme.text.opacity(0.22), lineWidth: 1.5)
                        .opacity(done ? 0 : 1)
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .scaleEffect(done ? 1 : 0.3)
                        .opacity(done ? 1 : 0)
                }
                .frame(width: 26, height: 26)
            }
            .padding(.horizontal, 26)
            .frame(minHeight: height)
            .background {
                Capsule().fill(Theme.green500).opacity(done ? 1 : 0)
                Capsule().strokeBorder(Theme.text.opacity(done ? 0 : 0.16), lineWidth: 1.5)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.32, dampingFraction: 0.62), value: done)
        .accessibilityLabel(kind.title)
        .accessibilityValue(done ? "済み" : "まだ")
        .accessibilityHint(done ? "押すと取り消します" : "押すと記録します")
    }
}

/// 押している間だけ少し沈む
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// 上の見出しと、同期の様子(文字は出さず印だけ)
struct AppHeader: View {
    @Environment(LogStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Text("パキラの水やり記録")
                .font(.maru(17, relativeTo: .headline))
                .foregroundStyle(Theme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            SyncMark(state: store.syncState, pendingCount: store.pendingCount)
        }
        .frame(minHeight: 32)
        .padding(.horizontal, 6)
        .padding(.top, 8)
    }
}

private struct SyncMark: View {
    let state: LogStore.SyncState
    let pendingCount: Int

    var body: some View {
        Group {
            switch state {
            case .syncing:
                ProgressView().controlSize(.small).tint(Theme.green600)
                    .accessibilityLabel("同期中")
            case .offline:
                Image(systemName: "icloud.slash")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.textMuted)
                    .accessibilityLabel(pendingCount > 0 ? "未送信の記録が\(pendingCount)件。つながったら送ります" : "オフライン")
            case .idle:
                EmptyView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: state)
    }
}
