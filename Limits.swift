import Foundation

struct Window: Decodable {
    let label: String
    let used_percent: Double
    let resets_at: String?
    var left: Int { Int(ceil(100 - used_percent)) }
    var reset: Date? {
        guard let raw = resets_at else { return nil }
        let fmt = ISO8601DateFormatter()
        if let date = fmt.date(from: raw) { return date }
        fmt.formatOptions.insert(.withFractionalSeconds)
        return fmt.date(from: raw)
    }
}

struct Limits {
    struct Response: Decodable {
        let provider: String
        let plan: String?
        let windows: [Window]
        let unavailable_reason: String?
    }
    let session, week: Window
    let plan: String
    var title: String { "ϟ \(session.left)%  ◇ \(week.left)%" }
    init(_ data: Data) throws {
        let result = try JSONDecoder().decode(Response.self, from: data)
        guard result.provider == "openai-codex", result.unavailable_reason == nil,
              let a = result.windows.first(where: { $0.label == "Session" }),
              let b = result.windows.first(where: { $0.label == "Weekly" }),
              [a,b].allSatisfy({ (0...100).contains($0.used_percent) })
        else { throw CocoaError(.fileReadCorruptFile) }
        session = a
        week = b
        plan = result.plan ?? "Codex"
    }
}
