import SwiftUI
private typealias ViewState<Value> = State<Value>

private let cal = Ledger.calendar
private let jade = Color(red: 0.05, green: 0.51, blue: 0.46)
private func money(_ value: Int) -> String {
    value.formatted(.number.locale(Locale(identifier: "ja_JP"))) + " 円"
}

@main
struct TechoApp: App {
    var body: some Scene {
        WindowGroup {
            Dashboard()
                .environment(\.locale, Locale(identifier: "ja_JP"))
                .environment(\.calendar, cal)
                .environment(\.timeZone, cal.timeZone)
                .tint(jade)
        }
    }
}

private struct Draft: Identifiable {
    let id = UUID()
    let payment: Payment
    let isNew: Bool
}

private struct Dashboard: View {
    @ViewState private var ledger = Ledger()
    @ViewState private var month = Date()
    @ViewState private var draft: Draft?
    @ViewState private var failed = false
    private let file = URL.documentsDirectory.appending(path: "payments.json")
    private var items: [Payment] { ledger.month(month) }

    var body: some View {
        NavigationStack {
            List {
                summary
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                Section("引き落とし予定  ·  \(items.count)件") {
                    ForEach(items) { item in
                        Button { draft = Draft(payment: item, isNew: false) } label: {
                            CardRow(card: item.card, payment: item)
                        }
                    }
                    if items.isEmpty {
                        Text("下のカードを選んで予定を入力できます。")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Section("未入力のカード") {
                    ForEach(Card.allCases.filter { !used.contains($0) }) { card in
                        Button { add(card) } label: { CardRow(card: card, payment: nil) }
                    }
                }
            }
            .navigationTitle("ひきおとし手帳")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("今月") { month = Date() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("予定を追加", systemImage: "plus") { add(.card1) }
                }
            }
            .disabled(failed)
            .task { load() }
            .alert("記録を読み込めませんでした", isPresented: $failed) {
                Button("再読み込み") { Task { load() } }
            }
            .sheet(item: $draft) { value in
                Editor(draft: value) { payment in
                    var next = ledger
                    if let payment { next.save(payment) }
                    else { next.delete(value.payment) }
                    try next.write(file)
                    ledger = next
                    if let payment { month = payment.date }
                    draft = nil
                }
            }
        }
    }

    private var used: Set<Card> { Set(items.map(\.card)) }

    private func load() {
        do { ledger = try Ledger.read(file); failed = false }
        catch { failed = true }
    }

    private func add(_ card: Card) {
        let date = cal.isDate(month, equalTo: Date(), toGranularity: .month)
            ? Date() : cal.dateInterval(of: .month, for: month)!.start
        draft = Draft(payment: Payment(card: card, date: date, yen: 0), isNew: true)
    }

    private func arrow(_ step: Int) -> some View {
        Button {
            month = cal.date(byAdding: .month, value: step, to: month)!
        } label: {
            Image(systemName: step < 0 ? "chevron.left" : "chevron.right")
                .frame(width: 44, height: 44).background(.white.opacity(0.12), in: Circle())
        }
        .accessibilityLabel(step < 0 ? "前月" : "翌月")
        .buttonStyle(.plain)
    }

    private var summary: some View {
        VStack(spacing: 10) {
            HStack {
                arrow(-1)
                Spacer()
                Text(month, format: .dateTime.year().month()).font(.headline)
                Spacer()
                arrow(1)
            }
            Text("引き落とし合計").font(.subheadline)
            Text(money(items.total))
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.45)
            HStack(spacing: 5) {
                ForEach(Card.allCases) { card in
                    Capsule().fill(used.contains(card) ? Color.mint : .white.opacity(0.22))
                        .frame(height: 5)
                }
                Text("\(used.count)/7枚 入力済み").font(.caption).fixedSize(horizontal: true, vertical: false)
            }.padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(LinearGradient(colors: [Color(red: 0.08, green: 0.43, blue: 0.42),
            Color(red: 0.03, green: 0.20, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22))
    }
}

private struct CardRow: View {
    let card: Card
    let payment: Payment?
    private var color: Color {
        switch card {
        case .card1: .green
        case .card2: .pink
        case .card3: .blue
        case .card4: .orange
        case .card5: .gray
        case .card6: .indigo
        case .card7: .red
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "creditcard.fill").font(.title2).foregroundStyle(color.gradient)
            VStack(alignment: .leading, spacing: 4) {
                Text(card.rawValue).font(.subheadline.weight(.medium))
                if let payment {
                    Text(payment.date, format: .dateTime.month().day().weekday())
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 2)
            if let payment {
                Text(money(payment.yen)).font(.headline).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.65)
            } else {
                Image(systemName: "plus.circle").foregroundStyle(jade)
            }
        }
        .foregroundStyle(Color.primary)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

private struct Editor: View {
    @Environment(\.dismiss) private var dismiss
    let draft: Draft
    let commit: (Payment?) throws -> Void
    @ViewState private var item: Payment
    @ViewState private var amount: String
    @ViewState private var deleting = false
    @ViewState private var failed = false

    init(draft: Draft, commit: @escaping (Payment?) throws -> Void) {
        self.draft = draft
        self.commit = commit
        _item = State(initialValue: draft.payment)
        _amount = State(initialValue: draft.isNew ? "" : String(draft.payment.yen))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("カード", selection: $item.card) {
                        ForEach(Card.allCases) { Text($0.rawValue).tag($0) }
                    }
                    DatePicker("引き落とし予定日", selection: $item.date, displayedComponents: .date)
                    HStack {
                        Text("金額")
                        TextField("0", text: $amount).keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing).accessibilityLabel("金額")
                        Text("円")
                    }
                } footer: {
                    if !amount.isEmpty && Payment.parse(amount) == nil {
                        Text("金額は12桁以内の整数で入力してください。").foregroundStyle(.red)
                    }
                }
                if !draft.isNew {
                    Button("この予定を削除", role: .destructive) { deleting = true }
                        .confirmationDialog("この予定を削除しますか？", isPresented: $deleting, titleVisibility: .visible) {
                            Button("削除", role: .destructive) { apply(nil) }
                        }
                }
            }
            .navigationTitle(draft.isNew ? "予定を追加" : "予定を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard let yen = Payment.parse(amount) else { return }
                        var payment = item
                        payment.yen = yen
                        payment.date = cal.startOfDay(for: item.date)
                        apply(payment)
                    }.disabled(Payment.parse(amount) == nil)
                }
            }
            .alert("保存できませんでした", isPresented: $failed) { Button("閉じる") {} }
        }
    }

    private func apply(_ payment: Payment?) {
        do { try commit(payment) } catch { failed = true }
    }
}
