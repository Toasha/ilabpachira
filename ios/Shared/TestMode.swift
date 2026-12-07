import Foundation

/// 開発用の試験モード(Debug ビルドだけ)。
/// 本物のスプレッドシートの代わりに、端末の中の偽のシートを使う。手元の記録も別のファイルに分ける。
/// 起動の引数: -mockSheet(試験モード)、-mockOffline(つながらない状態)、-mockSlow(通信が遅い状態)、-mockReset(偽のシートと記録を作り直す)
enum TestMode {
    private static let defaults = UserDefaults(suiteName: LogFile.appGroup)

    #if DEBUG
    static var isMock: Bool { defaults?.bool(forKey: "mockSheet") ?? false }
    static var isOffline: Bool { defaults?.bool(forKey: "mockOffline") ?? false }
    static var isSlow: Bool { defaults?.bool(forKey: "mockSlow") ?? false }

    /// アプリの起動時に呼ぶ。ウィジェットも同じ設定を読めるよう App Group に書く。
    static func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        defaults?.set(args.contains("-mockSheet"), forKey: "mockSheet")
        defaults?.set(args.contains("-mockOffline"), forKey: "mockOffline")
        defaults?.set(args.contains("-mockSlow"), forKey: "mockSlow")
        if args.contains("-mockReset") { MockSheet.reset() }
    }
    #else
    static let isMock = false
    static let isOffline = false
    static let isSlow = false
    static func applyLaunchArguments() {}
    #endif
}

#if DEBUG
/// 偽のシート。App Group の中の JSON に持つ。
enum MockSheet {
    private static var url: URL {
        LogFile.directory.appendingPathComponent("mock-sheet.json")
    }

    static func load() -> [String: WateringEntry] {
        guard let data = try? Data(contentsOf: url),
              let logs = try? JSONDecoder().decode([String: WateringEntry].self, from: data) else { return seed() }
        return logs
    }

    static func save(_ logs: [String: WateringEntry]) {
        if let data = try? JSONEncoder().encode(logs) { try? data.write(to: url, options: .atomic) }
    }

    /// 今日から見て、3日前に両方、5日前に葉水だけ、の記録を用意する
    static func seed() -> [String: WateringEntry] {
        let cal = DayKey.calendar
        var logs: [String: WateringEntry] = [:]
        for (ago, soil, mist) in [(3, true, true), (5, false, true), (9, true, false), (12, true, true)] {
            let key = DayKey.key(for: cal.date(byAdding: .day, value: -ago, to: Date())!)
            logs[key] = WateringEntry(date: key, soil: soil, mist: mist)
        }
        save(logs)
        return logs
    }

    static func reset() {
        _ = seed()
        try? FileManager.default.removeItem(at: LogFile.directory.appendingPathComponent(LogFile.mockFileName))
    }
}
#endif
