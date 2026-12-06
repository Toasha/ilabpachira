import Foundation

/// アプリとウィジェットで共有する保存ファイル(App Group の中)。
/// 読み書きは必ず `LogFile.update` か `LogFile.load` を通す。2つのプロセスの間はファイルの鍵(flock)で順番を守る。
struct LogFile: Codable, Sendable {
    static let appGroup = "group.com.shodaiyano.pachiralog"
    static let mockFileName = "watering-logs-mock.json"

    var logs: [String: WateringEntry] = [:]
    /// まだスプレッドシートに送れていない変更。項目ごとに持つ(ほかの人が同じ日の別の項目を押しても消さないように)
    var pending: [PendingChange] = []
    var lastSynced: Date?

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        logs = try c.decodeIfPresent([String: WateringEntry].self, forKey: .logs) ?? [:]
        pending = (try? c.decodeIfPresent([PendingChange].self, forKey: .pending)) ?? []
        lastSynced = try c.decodeIfPresent(Date.self, forKey: .lastSynced)
    }

    // MARK: - 場所と鍵

    static var directory: URL {
        let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 試験モードでは別のファイルにする(試しに押した分が本物のシートへ送られないように)
    private static var url: URL {
        directory.appendingPathComponent(TestMode.isMock ? mockFileName : "watering-logs.json")
    }

    private static func withFileLock<T>(_ body: () throws -> T) rethrows -> T {
        let lockPath = directory.appendingPathComponent("watering-logs.lock").path
        let fd = open(lockPath, O_CREAT | O_RDWR, 0o644)
        if fd >= 0 { flock(fd, LOCK_EX) }
        defer { if fd >= 0 { flock(fd, LOCK_UN); close(fd) } }
        return try body()
    }

    private static func readUnlocked() -> LogFile {
        guard let data = try? Data(contentsOf: url) else { return LogFile() }
        if let file = try? JSONDecoder().decode(LogFile.self, from: data) { return file }
        // 読めないファイルは消さずに別名で残す
        let broken = url.deletingPathExtension().appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: url, to: broken)
        return LogFile()
    }

    static func load() -> LogFile {
        withFileLock { readUnlocked() }
    }

    /// 読む → 直す → 書く を、鍵をかけたまま行う
    @discardableResult
    static func update<T>(_ change: (inout LogFile) -> T) -> (LogFile, T) {
        withFileLock {
            var file = readUnlocked()
            let result = change(&file)
            if let data = try? JSONEncoder().encode(file) {
                try? data.write(to: url, options: .atomic)
            }
            return (file, result)
        }
    }

    // MARK: - 中身

    func entry(for key: String) -> WateringEntry {
        logs[key] ?? .empty(key)
    }

    mutating func set(_ kind: WateringKind, _ value: Bool, on key: String) {
        var e = entry(for: key)
        e.set(kind, value)
        logs[key] = e
        pending.removeAll { $0.date == key && $0.kind == kind }
        pending.append(PendingChange(date: key, kind: kind, value: value))
    }

    /// スプレッドシートを正として取り込み、まだ送れていない手元の変更だけを上に重ねる。
    /// シート側で消えた(2年より古い)記録は、手元からも消える。
    mutating func merge(remote: [String: WateringEntry]) {
        logs = remote
        for change in pending {
            var e = entry(for: change.date)
            e.set(change.kind, change.value)
            logs[change.date] = e
        }
        lastSynced = Date()
    }
}

struct PendingChange: Codable, Equatable, Sendable {
    var date: String
    var kind: WateringKind
    var value: Bool
}
