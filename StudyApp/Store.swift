import Foundation
import Observation

@Observable
final class Store {
    var data = AppData()
    private let url: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("studyapp.json")

    static let sample = """
    Gdzie zachodzi fotosynteza? | W chloroplastach
    Co powstaje w fazie jasnej? | ATP, NADPH i tlen
    Co wiąże się w cyklu Calvina? | Dwutlenek węgla (CO2)
    Która faza wymaga bezpośrednio światła? | Faza jasna
    Jaki barwnik pochłania światło? | Chlorofil
    Gdzie zachodzi cykl Calvina? | W stromie chloroplastu
    """

    init() {
        if let d = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(AppData.self, from: d) {
            data = decoded
        }
        if !data.seeded {
            data.seeded = true
            data.notes.append(Note(subject: "Biologia", title: "Fotosynteza", cards: Store.parse(Store.sample)))
            save()
        }
    }

    func save() {
        guard let d = try? JSONEncoder().encode(data) else { return }
        try? d.write(to: url, options: .atomic)
    }

    // MARK: - Dane

    var subjects: [String] { Array(Set(data.notes.map(\.subject))).sorted() }

    func notes(in subject: String) -> [Note] { data.notes.filter { $0.subject == subject } }

    func find(_ r: Ref) -> (note: Note, card: Card)? {
        guard let n = data.notes.first(where: { $0.id == r.note }),
              let c = n.cards.first(where: { $0.id == r.card }) else { return nil }
        return (n, c)
    }

    func allRefs() -> [Ref] {
        data.notes.flatMap { n in
            n.cards.filter { !$0.q.isEmpty && !$0.a.isEmpty }.map { Ref(note: n.id, card: $0.id) }
        }
    }

    func allAnswers() -> [String] {
        data.notes.flatMap { $0.cards.map(\.a) }
    }

    func deleteNote(_ id: UUID) {
        data.notes.removeAll { $0.id == id }
    }

    func addSample() {
        data.notes.insert(Note(subject: "Biologia", title: "Fotosynteza", cards: Store.parse(Store.sample)), at: 0)
    }

    func wipe() {
        data = AppData()
        data.seeded = true
    }

    static func parse(_ text: String) -> [Card] {
        var out: [Card] = []
        for line in text.components(separatedBy: .newlines) {
            guard let i = line.firstIndex(of: "|") else { continue }
            let q = String(line[..<i]).trimmingCharacters(in: .whitespaces)
            let a = String(line[line.index(after: i)...]).trimmingCharacters(in: .whitespaces)
            if !q.isEmpty && !a.isEmpty { out.append(Card(q: q, a: a)) }
        }
        return out
    }

    static func similarity(_ given: String, _ correct: String) -> Double {
        func words(_ s: String) -> [String] {
            s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { $0.count > 1 }
        }
        let b = words(correct)
        guard !b.isEmpty else { return 0 }
        let set = Set(words(given))
        return Double(b.filter { set.contains($0) }.count) / Double(b.count)
    }

    // MARK: - Powtórki

    static func dayKey(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    private func calc(_ c: Card, _ g: Grade) -> (ivl: Int, ease: Double) {
        switch g {
        case .again:
            return (0, max(1.3, c.ease - 0.2))
        case .hard:
            return (c.ivl == 0 ? 1 : max(1, Int((Double(c.ivl) * 1.2).rounded())), max(1.3, c.ease - 0.15))
        case .good:
            return (c.ivl == 0 ? 1 : Int((Double(c.ivl) * c.ease).rounded()), c.ease)
        case .easy:
            return (c.ivl == 0 ? 4 : Int((Double(c.ivl) * c.ease * 1.3).rounded()), c.ease + 0.15)
        }
    }

    func preview(_ c: Card, _ g: Grade) -> String {
        if g == .again { return "10 min" }
        let d = calc(c, g).ivl
        return "\(d) \(d == 1 ? "dzień" : "dni")"
    }

    func grade(_ r: Ref, _ g: Grade) {
        guard let ni = data.notes.firstIndex(where: { $0.id == r.note }),
              let ci = data.notes[ni].cards.firstIndex(where: { $0.id == r.card }) else { return }
        var c = data.notes[ni].cards[ci]
        let isNew = c.isNew
        let res = calc(c, g)
        c.ivl = res.ivl
        c.ease = res.ease
        c.due = g == .again ? Date().addingTimeInterval(600) : Date().addingTimeInterval(Double(res.ivl) * 86_400)
        if g == .again { c.lapses += 1 }
        c.reps += 1
        data.notes[ni].cards[ci] = c

        let k = Store.dayKey(Date())
        var L = data.log[k] ?? DayLog()
        L.reviews += 1
        if g != .again { L.good += 1 }
        if isNew { L.news += 1 }
        data.log[k] = L
        touchStreak()
    }

    func dueRefs() -> [Ref] {
        let now = Date()
        var rev: [(Ref, Date)] = []
        var news: [Ref] = []
        for n in data.notes {
            for c in n.cards where !c.q.isEmpty && !c.a.isEmpty {
                let r = Ref(note: n.id, card: c.id)
                if c.reps > 0 && c.due <= now { rev.append((r, c.due)) }
                else if c.reps == 0 { news.append(r) }
            }
        }
        let todayNew = data.log[Store.dayKey(now)]?.news ?? 0
        let left = max(0, data.settings.newPerDay - todayNew)
        return rev.sorted { $0.1 < $1.1 }.map { $0.0 } + news.prefix(left)
    }

    private func touchStreak() {
        let k = Store.dayKey(Date())
        if data.streakLast == k { return }
        let y = Store.dayKey(Date().addingTimeInterval(-86_400))
        data.streakDays = data.streakLast == y ? data.streakDays + 1 : 1
        data.streakLast = k
    }

    func week() -> (reviews: Int, good: Int) {
        var r = 0, g = 0
        for i in 0..<7 {
            if let L = data.log[Store.dayKey(Date().addingTimeInterval(-Double(i) * 86_400))] {
                r += L.reviews
                g += L.good
            }
        }
        return (r, g)
    }

    func reviewsLast(days: Int) -> [Int] {
        (0..<days).reversed().map { i in
            data.log[Store.dayKey(Date().addingTimeInterval(-Double(i) * 86_400))]?.reviews ?? 0
        }
    }

    func masteredCount() -> Int {
        data.notes.reduce(0) { total, note in total + note.cards.filter { $0.isMastered }.count }
    }

    // MARK: - Kopia zapasowa

    func exportJSON() -> String {
        guard let d = try? JSONEncoder().encode(data) else { return "" }
        return String(decoding: d, as: UTF8.self)
    }

    func importJSON(_ text: String) -> Int? {
        guard let d = text.data(using: .utf8),
              var imported = try? JSONDecoder().decode(AppData.self, from: d) else { return nil }
        for i in imported.notes.indices {
            imported.notes[i].id = UUID()
            for j in imported.notes[i].cards.indices {
                imported.notes[i].cards[j].id = UUID()
            }
        }
        data.notes = imported.notes + data.notes
        return imported.notes.count
    }
}
