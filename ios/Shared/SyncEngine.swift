import Foundation

/// 送る・取りに行くを1か所にまとめる。同じプロセスの中では actor で1つずつ順に行う。
actor SyncEngine {
    static let shared = SyncEngine()

    enum Result { case synced, offline }

    /// 送り待ちを古い順に送る。すべて送れたら true
    func flush(api: SheetAPI = SheetAPI()) async -> Bool {
        while let (change, fallback) = Self.nextPending() {
            do {
                try await api.send(change, fallback: fallback)
                Self.remove(change)
            } catch SheetAPI.APIError.rejected {
                // サーバーが断った物は送り直さない(後ろが詰まらないように)
                Self.remove(change)
            } catch {
                return false
            }
        }
        return true
    }

    /// 送ってから、みんなの記録を取りに行く
    func sync(api: SheetAPI = SheetAPI()) async -> Result {
        let sent = await flush(api: api)
        guard let remote = try? await api.fetchAll() else { return .offline }
        let (file, _) = LogFile.update { $0.merge(remote: remote) }
        return sent && file.pending.isEmpty ? .synced : .offline
    }

    private static func nextPending() -> (PendingChange, WateringEntry)? {
        let file = LogFile.load()
        guard let change = file.pending.first else { return nil }
        return (change, file.entry(for: change.date))
    }

    private static func remove(_ change: PendingChange) {
        LogFile.update { file in
            // 送っている間に押し直されていたら、新しい方は残す
            if let i = file.pending.firstIndex(of: change) { file.pending.remove(at: i) }
        }
    }
}

/// 時間を区切って待つ。間に合わなければ nil
func withDeadline<T: Sendable>(seconds: Double, _ work: @escaping @Sendable () async -> T) async -> T? {
    await withTaskGroup(of: T?.self) { group in
        group.addTask { await work() }
        group.addTask { try? await Task.sleep(for: .seconds(seconds)); return nil }
        let first = await group.next() ?? nil
        group.cancelAll()
        return first
    }
}
