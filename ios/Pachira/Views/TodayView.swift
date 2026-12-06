import SwiftUI
import UIKit

/// 「チェック」: きょうの2つを押して記録する。
/// 上から「いつ(日付とこの7日)」→ 間 →「やること(2行)」。押す所は親指の届く下に置く。
struct TodayView: View {
    @Environment(LogStore.self) private var store
    @State private var now = Date()
    @State private var editing: String?

    private var todayKey: String { DayKey.key(for: now) }
    private var entry: WateringEntry { store.entry(for: todayKey) }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    AppHeader()
                    // いつ: 日付と、きょうで終わる7日を1つのまとまりに
                    dateHeading
                        .padding(.top, 14)
                    WeekStrip(today: now) { key in
                        editing = key == todayKey ? nil : key
                    }
                    .padding(.top, 18)
                    Spacer(minLength: 40)
                    // やること: 下に寄せる
                    VStack(spacing: 0) {
                        ForEach(WateringKind.allCases) { kind in
                            TodayRow(kind: kind, done: entry.value(kind)) {
                                store.set(kind, !entry.value(kind), on: todayKey)
                            }
                        }
                    }
                    .overlay(alignment: .bottom) { Hairline() }
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(minHeight: geo.size.height, alignment: .top)
            }
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.sync() }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: Binding(get: { editing.map(DayTarget.init) }, set: { editing = $0?.key })) { t in
            DayEditSheetHost(key: t.key)
        }
        // 日付が変わったら「きょう」を更新する
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in now = Date() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in now = Date() }
    }

    private struct DayTarget: Identifiable {
        let key: String
        var id: String { key }
    }

    // 見出し: 大きな日付と、小さな曜日
    private var dateHeading: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(DayKey.calendar.component(.month, from: now))月\(DayKey.calendar.component(.day, from: now))日")
                .font(.maru(40, bold: true, relativeTo: .largeTitle))
                .foregroundStyle(Theme.text)
            Text(now.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "ja_JP"))))
                .font(.maru(14, bold: false, relativeTo: .subheadline))
                .foregroundStyle(Theme.textMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// この7日。曜日・日付・その日の印。きょう以外は押すと直せる
private struct WeekStrip: View {
    @Environment(LogStore.self) private var store
    let today: Date
    let onTap: (String) -> Void

    var body: some View {
        let cal = DayKey.calendar
        let days = (0..<7).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { d in
                let e = store.entry(for: DayKey.key(for: d))
                let isToday = cal.isDate(d, inSameDayAs: today)
                VStack(spacing: 6) {
                    Text(d.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "ja_JP"))))
                        .font(.maru(11, bold: false, relativeTo: .caption2))
                        .foregroundStyle(Theme.textMuted)
                    Text("\(cal.component(.day, from: d))")
                        .font(.maru(14, bold: isToday, relativeTo: .footnote))
                        .monospacedDigit()
                        .foregroundStyle(isToday ? .white : Theme.text)
                        .padding(4)
                        .frame(minWidth: 30, minHeight: 30)
                        .background { if isToday { Circle().fill(Theme.text) } }
                    HStack(spacing: 2) {
                        if e.mist { KindIcon(kind: .mist, size: 10) }
                        if e.soil { KindIcon(kind: .soil, size: 10) }
                    }
                    .foregroundStyle(Theme.green500)
                    .frame(height: 12)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { onTap(DayKey.key(for: d)) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label(d, e, isToday: isToday))
                .accessibilityAddTraits(isToday ? [] : .isButton)
            }
        }
    }
}

private extension WeekStrip {
    func label(_ d: Date, _ e: WateringEntry, isToday: Bool) -> String {
        var parts = [DayKey.short(d)]
        if isToday { parts.append("きょう") }
        if e.mist { parts.append("葉水済み") }
        if e.soil { parts.append("土への水やり済み") }
        return parts.joined(separator: "、")
    }
}

/// 1行: 印・名前・右端の丸。押すたびに済み/まだが入れ替わる
private struct TodayRow: View {
    let kind: WateringKind
    let done: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                KindIcon(kind: kind, size: 24)
                    .foregroundStyle(Theme.green500)
                    .frame(width: 32)
                Text(kind.title)
                    .font(.maru(20, bold: false, relativeTo: .title3))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(done ? Theme.green500 : Theme.text.opacity(0.2))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 104)
            .overlay(alignment: .top) { Hairline() }
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .sensoryFeedback(done ? .success : .impact(weight: .light), trigger: done)
        .accessibilityLabel(kind.title)
        .accessibilityValue(done ? "済み" : "まだ")
        .accessibilityHint(done ? "押すと取り消します" : "押すと記録します")
    }
}

/// 押している間だけ少し薄くする
private struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 行を区切るごく薄い線
struct Hairline: View {
    var body: some View {
        Rectangle().fill(Theme.text.opacity(0.08)).frame(height: 1)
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
