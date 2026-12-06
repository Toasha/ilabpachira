import Foundation

/// 1日分の記録。スプレッドシートの1行と同じ形。
struct WateringEntry: Codable, Equatable, Sendable {
    var date: String   // YYYY-MM-DD
    var soil: Bool     // 土への水やり
    var mist: Bool     // 葉水

    static func empty(_ date: String) -> WateringEntry {
        WateringEntry(date: date, soil: false, mist: false)
    }
}

enum WateringKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case mist, soil
    var id: String { rawValue }

    var title: String {
        switch self {
        case .soil: "土への水やり"
        case .mist: "葉水"
        }
    }
}

extension WateringEntry {
    func value(_ kind: WateringKind) -> Bool {
        kind == .soil ? soil : mist
    }

    mutating func set(_ kind: WateringKind, _ value: Bool) {
        switch kind {
        case .soil: soil = value
        case .mist: mist = value
        }
    }

    var isEmpty: Bool { !soil && !mist }
}

/// 日付の扱い。端末の暦と時刻帯で「今日」を決める(Web版と同じ)。
enum DayKey {
    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        return cal
    }

    static func key(for date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(from key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    private static let weekdays = ["日", "月", "火", "水", "木", "金", "土"]

    /// 2026年12月6日 (土)
    static func japanese(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        return "\(c.year ?? 0)年\(c.month ?? 0)月\(c.day ?? 0)日 (\(weekdays[(c.weekday ?? 1) - 1]))"
    }

    /// 12月6日 (土)
    static func short(_ date: Date) -> String {
        let c = calendar.dateComponents([.month, .day, .weekday], from: date)
        return "\(c.month ?? 0)月\(c.day ?? 0)日 (\(weekdays[(c.weekday ?? 1) - 1]))"
    }
}
