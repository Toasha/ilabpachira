import Foundation
import Observation
import WidgetKit

/// 画面に出す記録。中身は共有の保存ファイル(LogFile)で、ウィジェットからの変更も読み直す。
@MainActor
@Observable
final class LogStore {
    enum SyncState: Equatable {
        case idle
        case syncing
        case offline   // 送れていない変更がある、または読み込みに失敗した
    }

    private(set) var file = LogFile.load()
    private(set) var syncState: SyncState = .idle

    var hasLoadedOnce: Bool { file.lastSynced != nil || !file.logs.isEmpty }
    var pendingCount: Int { file.pending.count }

    func entry(for key: String) -> WateringEntry { file.entry(for: key) }

    /// ウィジェットで押された分を取り込む
    func reloadFromDisk() {
        file = LogFile.load()
    }

    func set(_ kind: WateringKind, _ value: Bool, on key: String) {
        (file, _) = LogFile.update { $0.set(kind, value, on: key) }
        WidgetCenter.shared.reloadAllTimelines()
        Task {
            let ok = await SyncEngine.shared.flush()
            file = LogFile.load()
            if syncState != .syncing { syncState = ok ? .idle : .offline }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    func sync() async {
        guard syncState != .syncing else { return }
        syncState = .syncing
        let result = await SyncEngine.shared.sync()
        file = LogFile.load()
        syncState = result == .synced ? .idle : .offline
        WidgetCenter.shared.reloadAllTimelines()
    }
}
