import SwiftUI
import WidgetKit
import AppIntents

struct WateringSnapshot: TimelineEntry {
    let date: Date
    let today: WateringEntry
    let hasPending: Bool

    static func from(_ file: LogFile, at date: Date) -> WateringSnapshot {
        let key = DayKey.key(for: date)
        return WateringSnapshot(
            date: date,
            today: file.entry(for: key),
            hasPending: !file.pending.isEmpty
        )
    }
}

struct WateringProvider: TimelineProvider {
    func placeholder(in context: Context) -> WateringSnapshot {
        WateringSnapshot(date: Date(), today: .empty(DayKey.key(for: Date())), hasPending: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (WateringSnapshot) -> Void) {
        completion(.from(LogFile.load(), at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WateringSnapshot>) -> Void) {
        Task {
            let local = LogFile.load()
            if !local.pending.isEmpty {
                // ボタンを押した直後: 通信を待たずに、手元の記録ですぐ描く。
                // 送るのは描いた後に試す。送れなかった時のために、1分後にもう一度描き直す
                completion(Self.timeline(local, next: Date().addingTimeInterval(60)))
                _ = await withDeadline(seconds: 8) {
                    await SyncEngine.shared.flush(api: SheetAPI(timeout: 6))
                }
                return
            }
            // ふだん: 研究室のほかの人の記録も拾う。時間がかかる時は手元の記録で描く
            _ = await withDeadline(seconds: 8) {
                await SyncEngine.shared.sync(api: SheetAPI(timeout: 6))
            }
            completion(Self.timeline(LogFile.load(), next: Date().addingTimeInterval(60 * 60)))
        }
    }

    /// 今と、次の0時(日付が変わったら「きょう」を空にする)の2つ
    private static func timeline(_ file: LogFile, next: Date) -> Timeline<WateringSnapshot> {
        let now = Date()
        let cal = DayKey.calendar
        let midnight = cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: now) ?? now)
        let entries = [WateringSnapshot.from(file, at: now), WateringSnapshot.from(file, at: midnight)]
        return Timeline(entries: entries, policy: .after(min(next, midnight)))
    }
}

// MARK: - 見た目

struct PachiraWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WateringSnapshot

    var body: some View {
        switch family {
        case .systemMedium: medium
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                SproutMark().frame(width: 16, height: 16)
                Text(DayKey.short(entry.date))
                    .foregroundStyle(Theme.text)
            }
            .font(.maru(12))
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            ForEach(WateringKind.allCases) { kind in
                WidgetToggle(kind: kind, done: entry.today.value(kind), compact: true)
            }
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                SproutMark().frame(width: 18, height: 18)
                Text(DayKey.short(entry.date))
                    .foregroundStyle(Theme.text)
                Spacer()
                if entry.hasPending {
                    Image(systemName: "icloud.slash").foregroundStyle(Theme.textMuted)
                }
            }
            .font(.maru(13))

            HStack(spacing: 10) {
                ForEach(WateringKind.allCases) { kind in
                    WidgetToggle(kind: kind, done: entry.today.value(kind), compact: false)
                }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

private struct WidgetToggle: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let kind: WateringKind
    let done: Bool
    let compact: Bool

    var body: some View {
        if done {
            pill
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(kind.title)、済み")
        } else {
            Button(intent: MarkWateredIntent(kind: kind)) { pill }
                .buttonStyle(.plain)
                .accessibilityLabel(kind.title)
                .accessibilityValue("まだ")
        }
    }

    private var pill: some View {
        let accented = renderingMode == .accented
        let filled = done && !accented
        let ink: Color = accented ? .primary : filled ? .white : Theme.text
        let markSize: CGFloat = compact ? 12 : 15
        return HStack(spacing: compact ? 2 : 4) {
            KindIcon(kind: kind, size: compact ? 13 : 16)
                .foregroundStyle(accented || filled ? ink : Theme.green500)
            Text(kind.title)
                .font(.maru(compact ? 12 : 14, bold: false, relativeTo: .caption))
                .lineLimit(1)
                .minimumScaleFactor(0.88)
                .foregroundStyle(ink)
            Spacer(minLength: 0)
            Group {
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: markSize, weight: .bold))
                        .foregroundStyle(ink)
                        .widgetAccentable(accented)
                } else {
                    Circle().strokeBorder(ink.opacity(accented ? 0.7 : 0.22), lineWidth: 1.5)
                }
            }
            .frame(width: markSize, height: markSize)
        }
        .padding(.horizontal, compact ? 6 : 8)
        .frame(maxWidth: .infinity)
        .frame(minHeight: compact ? 44 : 52, maxHeight: .infinity)
        .background {
            if filled {
                Capsule().fill(Theme.green500)
            } else {
                Capsule()
                    .strokeBorder(ink.opacity(accented ? (done ? 1 : 0.5) : 0.16), lineWidth: 1.5)
                    .widgetAccentable(accented && done)
            }
        }
        // 押せる範囲はカプセルの角まで含む四角(端を押してアプリが開かないように)
        .contentShape(Rectangle())
    }
}

struct PachiraWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PachiraWidget", provider: WateringProvider()) { entry in
            PachiraWidgetView(entry: entry)
                .containerBackground(Theme.bg, for: .widget)
        }
        .configurationDisplayName("今日の水やり")
        .description("ホーム画面から、葉水と土への水やりを記録できます。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PachiraWidgetBundle: WidgetBundle {
    var body: some Widget {
        PachiraWidget()
    }
}

#Preview(as: .systemMedium) {
    PachiraWidget()
} timeline: {
    WateringSnapshot(date: .now, today: WateringEntry(date: "", soil: true, mist: false), hasPending: false)
}
