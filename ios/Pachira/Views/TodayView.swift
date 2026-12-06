import SwiftUI

/// 「チェック」: きょうの2つを押して記録する
struct TodayView: View {
    @Environment(LogStore.self) private var store
    @State private var now = Date()

    private var todayKey: String { DayKey.key(for: now) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                AppHeader()

                // 見出し: 大きな日付と、小さな曜日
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
                .padding(.bottom, 10)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                VStack(spacing: 0) {
                    ForEach(WateringKind.allCases) { kind in
                        let done = store.entry(for: todayKey).value(kind)
                        TodayRow(kind: kind, done: done) {
                            store.set(kind, !done, on: todayKey)
                        }
                    }
                }
                .overlay(alignment: .bottom) { Hairline() }
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.sync() }
        .background(Theme.bg.ignoresSafeArea())
        // 日付が変わったら「きょう」を更新する
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in now = Date() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in now = Date() }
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
