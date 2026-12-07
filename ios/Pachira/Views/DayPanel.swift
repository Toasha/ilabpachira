import SwiftUI

/// 選んだ日と、その日の2つの札。片手で押せるように画面の下に置く。
/// 日付はカレンダーの「12月」より小さくし、見出しが2つ並んで重くならないようにする
struct DayPanel: View {
    @Environment(LogStore.self) private var store
    let today: Date
    @Binding var selected: String

    private var todayKey: String { DayKey.key(for: today) }
    private var day: Date { DayKey.date(from: selected) ?? today }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading
            VStack(spacing: 10) {
                ForEach(WateringKind.allCases) { kind in
                    let done = store.entry(for: selected).value(kind)
                    RecordPill(kind: kind, done: done, height: 72) { store.set(kind, !done, on: selected) }
                        .id("\(selected)-\(kind.rawValue)")
                        .transition(.opacity)
                }
            }
        }
    }

    // 選んだ日を大きめに、曜日を小さく。
    // 「きょうへ」は行の上に重ねて置く(出ても消えても、行の高さと下の札の位置が変わらないように)
    private var heading: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(DayKey.calendar.component(.month, from: day))月\(DayKey.calendar.component(.day, from: day))日")
                .font(.maru(26, bold: true, relativeTo: .title2))
                .foregroundStyle(Theme.text)
                .contentTransition(.numericText())
            Text(day.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "ja_JP"))))
                .font(.maru(13, bold: false, relativeTo: .subheadline))
                .foregroundStyle(Theme.textMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.trailing, 72)
        .overlay(alignment: Alignment(horizontal: .trailing, vertical: .firstTextBaseline)) {
            if selected != todayKey {
                Button("きょうへ") { withAnimation(.easeInOut(duration: 0.2)) { selected = todayKey } }
                    .font(.maru(13, relativeTo: .caption))
                    .foregroundStyle(Theme.green600)
                    .frame(minWidth: 44, minHeight: 44)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .contain)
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
    @State private var showsGuide = false

    var body: some View {
        HStack(spacing: 12) {
            Text("パキラの水やり記録")
                .font(.maru(17, relativeTo: .headline))
                .foregroundStyle(Theme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer()
            SyncMark(state: store.syncState, pendingCount: store.pendingCount)
            // ウィジェットの置き方の動画を開く
            Button { showsGuide = true } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(Theme.textMuted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("ウィジェットの置き方")
            .padding(.trailing, -10)
        }
        .frame(minHeight: 32)
        .sheet(isPresented: $showsGuide) { GuideVideoView() }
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
