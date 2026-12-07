import Foundation

/// Google スプレッドシート(GAS の Web アプリ)とのやり取り。Web 版と同じシートを使う。
struct SheetAPI: Sendable {
    static let defaultURL = URL(string: "https://script.google.com/macros/s/AKfycbz5YgmLc-IQPS_bD-onLyz6No-i4rTts64PR0T3mASLeWhPyrVWhLXXi5E6Au4c9Y0pzQ/exec")!

    var baseURL: URL = SheetAPI.defaultURL
    /// 1回のやり取りを待つ長さ。ウィジェットでは短くする
    var timeout: TimeInterval = 15

    enum APIError: Error {
        /// サーバーが断った。送り直しても通らないので捨てる
        case rejected
        /// つながらない、時間切れなど。あとで送り直す
        case transient
    }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    private struct Response: Decodable {
        let status: String
        let data: [String: WateringEntry]?
        let updated: Updated?
        struct Updated: Decodable {}
    }

    private func get(_ items: [URLQueryItem]) async throws -> Response {
        var comps = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        if !items.isEmpty { comps.queryItems = items }
        var request = URLRequest(url: comps.url!)
        request.timeoutInterval = timeout
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await Self.session.data(for: request)
        } catch {
            throw APIError.transient
        }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw APIError.transient }
        guard let decoded = try? JSONDecoder().decode(Response.self, from: data) else { throw APIError.transient }
        return decoded
    }

    func fetchAll() async throws -> [String: WateringEntry] {
        #if DEBUG
        if TestMode.isMock {
            try await Task.sleep(for: .milliseconds(TestMode.isSlow ? 6000 : 700))
            if TestMode.isOffline { throw APIError.transient }
            return MockSheet.load()
        }
        #endif
        let r = try await get([])
        guard r.status == "success", let logs = r.data else { throw APIError.transient }
        return logs
    }

    /// 1つの項目だけを書く(同じ日のもう一方の項目には触れない)。
    /// `fallback` は、まだ古い GAS が動いている時だけ使う、その日の手元の記録。
    func send(_ change: PendingChange, fallback: WateringEntry) async throws {
        #if DEBUG
        if TestMode.isMock {
            try await Task.sleep(for: .milliseconds(TestMode.isSlow ? 6000 : 400))
            if TestMode.isOffline { throw APIError.transient }
            var logs = MockSheet.load()
            var e = logs[change.date] ?? .empty(change.date)
            e.set(change.kind, change.value)
            logs[change.date] = e
            MockSheet.save(logs)
            return
        }
        #endif
        let r = try await get([
            URLQueryItem(name: "action", value: "set"),
            URLQueryItem(name: "date", value: change.date),
            URLQueryItem(name: "kind", value: change.kind.rawValue),
            URLQueryItem(name: "value", value: String(change.value)),
        ])
        if r.status == "success", r.updated != nil { return }
        if r.status == "error" { throw APIError.rejected }
        // 古い GAS は action=set を知らず、全件(data)を返してくる。その時だけ前の書き方で送る
        guard r.status == "success", r.data != nil else { throw APIError.transient }
        let old = try await get([
            URLQueryItem(name: "action", value: "update"),
            URLQueryItem(name: "date", value: fallback.date),
            URLQueryItem(name: "soil", value: String(fallback.soil)),
            URLQueryItem(name: "mist", value: String(fallback.mist)),
        ])
        if old.status == "success", old.updated != nil { return }
        throw old.status == "error" ? APIError.rejected : APIError.transient
    }
}
