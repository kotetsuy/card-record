import Foundation

enum Card: String, Codable, CaseIterable, Identifiable {
    case card1 = "カード1", card2 = "カード2", card3 = "カード3", card4 = "カード4"
    case card5 = "カード5", card6 = "カード6", card7 = "カード7"
    var id: Self { self }
}

struct Payment: Identifiable, Codable, Equatable {
    var id = UUID()
    var card: Card
    var date: Date
    var yen: Int

    static func parse(_ text: String) -> Int? {
        let digits = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: .widthInsensitive, locale: Locale(identifier: "ja_JP"))
        guard digits.range(of: #"^([0-9]+|[0-9]{1,3}(,[0-9]{3})+)$"#, options: .regularExpression) != nil,
              let value = Int(digits.replacingOccurrences(of: ",", with: "")),
              value <= 999_999_999_999 else { return nil }
        return value
    }
}

struct Ledger: Codable {
    static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return cal
    }()
    private(set) var entries: [Payment] = []

    func month(_ date: Date) -> [Payment] {
        entries.filter { Self.calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
            .sorted { $0.date < $1.date }
    }

    mutating func save(_ item: Payment) {
        delete(item)
        entries.append(item)
    }

    mutating func delete(_ item: Payment) {
        entries.removeAll { $0.id == item.id }
    }

    static func read(_ url: URL) throws -> Self {
        do { return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url)) }
        catch CocoaError.fileReadNoSuchFile { return Self() }
    }

    func write(_ url: URL) throws {
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}

extension Array where Element == Payment {
    var total: Int { reduce(0) { $0 + $1.yen } }
}
