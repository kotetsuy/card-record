import Foundation

let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
defer { try? FileManager.default.removeItem(at: file) }
var ledger = try Ledger.read(file)
let dec = Ledger.calendar.date(from: DateComponents(year: 2026, month: 12, day: 31))!
let jan = Ledger.calendar.date(byAdding: .day, value: 1, to: dec)!
assert(Card.allCases.count == 7)
assert(Payment.parse("１２，３４５") == 12345)
assert(Payment.parse("0") == 0)
for invalid in ["", "-2", "1.5", "1,23", "1000000000000"] { assert(Payment.parse(invalid) == nil) }
for card in Card.allCases { ledger.save(Payment(card: card, date: dec, yen: 1000)) }
var extra = Payment(card: .card1, date: dec, yen: 250)
ledger.save(extra)
assert(ledger.month(dec).total == 7250)
extra.date = jan
extra.yen = 320
ledger.save(extra)
try ledger.write(file)
ledger = try Ledger.read(file)
assert(ledger.month(dec).total == 7000 && ledger.month(jan).total == 320)
ledger.delete(extra)
assert(ledger.month(jan).isEmpty)
print("All checks passed")
