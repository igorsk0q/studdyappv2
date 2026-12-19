import Foundation

struct Card: Identifiable, Codable, Hashable {
    var id = UUID()
    var q: String
    var a: String
    var ivl: Int = 0
    var ease: Double = 2.5
    var due: Date = .distantPast
    var reps: Int = 0
    var lapses: Int = 0

    var isNew: Bool { reps == 0 }
    var isMastered: Bool { reps > 0 && ivl >= 21 }
    var isDue: Bool { isNew || due <= Date() }
}

struct Note: Identifiable, Codable, Hashable {
    var id = UUID()
    var subject: String
    var title: String
    var created = Date()
    var cards: [Card]
}

struct DayLog: Codable, Equatable {
    var reviews = 0
    var good = 0
    var news = 0
}

enum StudyMode: String, Codable, CaseIterable, Identifiable {
    case flip, quiz, typed
    var id: String { rawValue }
    var title: String {
        switch self {
        case .flip: return "Fiszki"
        case .quiz: return "Quiz"
        case .typed: return "Pisanie"
        }
    }
}

enum Grade: String, CaseIterable {
    case again, hard, good, easy
    var label: String {
        switch self {
        case .again: return "Nie umiem"
        case .hard: return "Trudne"
        case .good: return "Umiem"
        case .easy: return "Łatwe"
        }
    }
}

struct Settings: Codable, Equatable {
    var newPerDay = 20
    var mode: StudyMode = .flip
    var theme = "system"
}

struct AppData: Codable, Equatable {
    var notes: [Note] = []
    var settings = Settings()
    var log: [String: DayLog] = [:]
    var streakDays = 0
    var streakLast = ""
    var seeded = false
}

struct Ref: Hashable {
    let note: UUID
    let card: UUID
}

struct StudySession: Identifiable {
    let id = UUID()
    let refs: [Ref]
    let mode: StudyMode
}
