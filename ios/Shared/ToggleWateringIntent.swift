import AppIntents
import WidgetKit

extension WateringKind: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "記録の種類"
    static let caseDisplayRepresentations: [WateringKind: DisplayRepresentation] = [
        .soil: "土への水やり",
        .mist: "葉水",
    ]
}

/// ウィジェットのボタン: 今日の「土」「葉水」を済みにする。
/// ウィジェットからは取り消さない(押し間違いで消さないように)。取り消しはアプリから。
struct MarkWateredIntent: AppIntent {
    static let title: LocalizedStringResource = "今日の水やりを記録"
    static let isDiscoverable = false

    @Parameter(title: "種類")
    var kind: WateringKind

    init() {}
    init(kind: WateringKind) { self.kind = kind }

    func perform() async throws -> some IntentResult {
        let key = DayKey.key(for: Date())
        let (_, changed) = LogFile.update { file -> Bool in
            guard !file.entry(for: key).value(kind) else { return false }
            file.set(kind, true, on: key)
            return true
        }
        guard changed else { return .result() }
        // 通信を待つと、終わるまでウィジェットの見た目が変わらない。ここでは手元に保存するだけにして、すぐ終える。
        // 送るのは、このあとの描き直し(WateringProvider)とアプリを開いた時
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
