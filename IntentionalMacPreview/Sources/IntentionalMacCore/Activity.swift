import Foundation

public struct Activity: Codable, Identifiable, Equatable, Sendable {
    public let record_id: Int
    public let category: String
    public let title: String
    public let summary: String?
    public let start: Date
    public let end: Date
    public var id: Int { record_id }
    public var seconds: TimeInterval { max(0, end.timeIntervalSince(start)) }
    public var isIdle: Bool { ["idle", "system"].contains(category.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) }
    public init(record_id: Int, category: String, title: String, summary: String? = nil, start: Date, end: Date) {
        self.record_id = record_id; self.category = category; self.title = title; self.summary = summary; self.start = start; self.end = end
    }
}
public struct SourceStatus: Decodable, Sendable {
    public let schema_version: Int
    public let today: String
    public let time_zone: String
}
public struct Snapshot: Decodable, Sendable {
    public let schema_version: Int
    public let date: String
    public let time_zone: String
    public let cards: [Activity]
}
public struct Category: Decodable, Sendable {
    public let name: String
    public let color_hex: String
}
public struct CategoryList: Decodable, Sendable { public let categories: [Category] }
public struct CategoryTotal: Identifiable, Equatable, Sendable {
    public var id: String { category }
    public let category: String
    public let seconds: TimeInterval
}
public enum Journal {
    public static func unionSeconds(_ cards: [Activity]) -> TimeInterval {
        let sorted = cards.filter { $0.end > $0.start }.sorted { $0.start < $1.start }
        var total: TimeInterval = 0
        var boundary: Date?
        for card in sorted {
            let begin = max(card.start, boundary ?? card.start)
            total += max(0, card.end.timeIntervalSince(begin))
            boundary = max(boundary ?? card.end, card.end)
        }
        return total
    }
    public static func visible(_ records: [Activity], hideIdle: Bool) -> [Activity] {
        var seen = Set<Int>()
        return records.filter { $0.record_id > 0 && $0.end > $0.start && (!hideIdle || !$0.isIdle) }
            .sorted { $0.start == $1.start ? $0.record_id < $1.record_id : $0.start < $1.start }
            .filter { seen.insert($0.id).inserted }
    }
    public static func totals(_ cards: [Activity]) -> [CategoryTotal] {
        Dictionary(grouping: visible(cards, hideIdle: true), by: \.category).map {
            CategoryTotal(category: $0.key, seconds: unionSeconds($0.value))
        }.sorted { $0.seconds == $1.seconds ? $0.category < $1.category : $0.seconds > $1.seconds }
    }
    public static func duration(_ seconds: TimeInterval) -> String {
        let mins = max(0, Int(seconds / 60))
        if mins < 60 { return "\(mins)m" }
        return mins % 60 == 0 ? "\(mins / 60)h" : "\(mins / 60)h \(mins % 60)m"
    }
    public static func narrative(_ cards: [Activity], week: Bool = false) -> String {
        let clean = visible(cards, hideIdle: true)
        guard let first = totals(clean).first else { return "There are no recorded Mac activities in this period yet." }
        let time = duration(unionSeconds(clean))
        let second = totals(clean).dropFirst().first.map { " There was also \(duration($0.seconds)) of \($0.category.lowercased())." } ?? ""
        return "\(week ? "This week" : "This day") holds \(time) of recorded Mac activity. Most recorded time was spent in \(first.category.lowercased()) (\(duration(first.seconds))).\(second)"
    }
    public static func followUp(_ prompt: String, records: [Activity]) -> String {
        let cards = visible(records, hideIdle: true)
        guard !cards.isEmpty else { return "There is no recorded activity for this period yet." }
        let query = prompt.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if query.contains("longest") || query.contains("focus") {
            let longest = cards.max { $0.seconds < $1.seconds }!
            return "The longest recorded block was “\(longest.title)” (\(duration(longest.seconds))). Duration alone does not establish focus."
        }
        if query.contains("total") || query.contains("how much") || query.contains("category") || query.contains("categories") {
            let matches = totals(cards).filter { query.contains($0.category.lowercased()) }
            if let match = matches.first { return "\(match.category): \(duration(match.seconds)) of recorded activity." }
            return "Recorded time: \(duration(unionSeconds(cards))). " + totals(cards).map { "\($0.category): \(duration($0.seconds))" }.joined(separator: " · ")
        }
        if query.contains("what") && (query.contains("did") || query.contains("happen")) {
            return cards.prefix(8).map { "\($0.title) · \(duration($0.seconds))" }.joined(separator: "\n") + (cards.count > 8 ? "\nOpen Today for the rest." : "")
        }
        return "This local preview can answer about recorded time, categories, activities, and the longest block. Broader model-assisted reflection will need a configured provider."
    }
}
