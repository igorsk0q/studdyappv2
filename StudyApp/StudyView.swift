import SwiftUI

struct StudyView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var queue: [Ref]
    @State private var total: Int
    @State private var done = 0
    @State private var again = 0
    @State private var retried: Set<UUID> = []
    @State private var mode: StudyMode
    @State private var flipped = false
    @State private var picked: Int?
    @State private var choices: [String] = []
    @State private var typed = ""
    @State private var checked = false
    @State private var drag: CGFloat = 0

    init(refs: [Ref], mode: StudyMode) {
        _queue = State(initialValue: refs)
        _total = State(initialValue: refs.count)
        _mode = State(initialValue: mode)
    }

    private var current: (note: Note, card: Card)? {
        guard let r = queue.first else { return nil }
        return store.find(r)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let cur = current {
                    ScrollView {
                        VStack(spacing: 16) {
                            header(cur)
                            Picker("Tryb", selection: $mode) {
                                ForEach(StudyMode.allCases) { Text($0.title).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: mode) { _, _ in
                                resetCard()
                                prepare()
                            }
                            content(for: cur)
                        }
                        .padding()
                    }
                } else {
                    ContentUnavailableView {
                        Label("Gotowe", systemImage: "checkmark.seal")
                    } description: {
                        Text("Odpowiedzi: \(done), w tym do powtórki: \(again).")
                    } actions: {
                        Button("Zamknij") { dismiss() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .background(AppBackground())
            .navigationTitle("Nauka")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zakończ") { dismiss() }
                }
            }
            .onAppear { prepare() }
        }
    }

    private func header(_ cur: (note: Note, card: Card)) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(done + 1) z \(total)").foregroundStyle(.secondary)
                Spacer()
                Text(cur.note.subject).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(done), total: Double(max(total, 1)))
        }
    }

    @ViewBuilder
    private func content(for cur: (note: Note, card: Card)) -> some View {
        switch mode {
        case .flip: flipView(cur)
        case .quiz: quizView(cur)
        case .typed: typedView(cur)
        }
    }

    private func questionCard(_ cur: (note: Note, card: Card)) -> some View {
        Text(cur.card.q)
            .font(.title2.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 200)
            .padding(24)
            .glassCard(cornerRadius: 30)
    }

    private func flipView(_ cur: (note: Note, card: Card)) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 18) {
                Text(cur.card.q)
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                if flipped {
                    Divider()
                    Text(cur.card.a)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Dotknij, żeby zobaczyć odpowiedź")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 260)
            .padding(24)
            .glassCard(cornerRadius: 30)
            .offset(x: drag)
            .rotationEffect(.degrees(Double(drag) / 25))
            .contentShape(Rectangle())
            .onTapGesture { flipped.toggle() }
            .gesture(
                DragGesture()
                    .onChanged { drag = $0.translation.width }
                    .onEnded { v in
                        let w = v.translation.width
                        if flipped && abs(w) > 100 {
                            answer(w > 0 ? .good : .again)
                        }
                        withAnimation(.spring) { drag = 0 }
                    }
            )

            if flipped {
                gradeRow(cur.card, grades: Grade.allCases)
            } else {
                Button("Pokaż odpowiedź") { flipped = true }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        }
    }

    private func quizView(_ cur: (note: Note, card: Card)) -> some View {
        VStack(spacing: 12) {
            questionCard(cur)
            if choices.isEmpty {
                Text("Quiz potrzebuje co najmniej dwóch fiszek. Na razie pokazuję fiszkę.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Pokaż odpowiedź") { flipped = true }
                    .buttonStyle(.bordered)
                if flipped {
                    Text(cur.card.a).font(.title3).padding()
                    gradeRow(cur.card, grades: Grade.allCases)
                }
            } else {
                ForEach(Array(choices.enumerated()), id: \.offset) { i, option in
                    Button {
                        if picked == nil { picked = i }
                    } label: {
                        Text(option)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(optionColor(i, option, cur.card.a),
                                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                if let p = picked {
                    Button("Dalej") {
                        answer(choices[p] == cur.card.a ? .good : .again)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
        }
    }

    private func optionColor(_ i: Int, _ option: String, _ correct: String) -> Color {
        guard let p = picked else { return Color.primary.opacity(0.06) }
        if option == correct { return Color.green.opacity(0.3) }
        if i == p { return Color.red.opacity(0.3) }
        return Color.primary.opacity(0.04)
    }

    private func typedView(_ cur: (note: Note, card: Card)) -> some View {
        VStack(spacing: 12) {
            questionCard(cur)
            if !checked {
                TextEditor(text: $typed)
                    .frame(minHeight: 120)
                    .scrollContentBackground(.hidden)
                    .padding(12)
                    .glassCard(cornerRadius: 18)
                Button("Sprawdź") { checked = true }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Twoja odpowiedź").font(.caption).foregroundStyle(.secondary)
                    Text(typed.isEmpty ? "—" : typed)
                    Text("Poprawna odpowiedź").font(.caption).foregroundStyle(.secondary)
                    Text(cur.card.a).font(.headline)
                    Text(feedback(typed, cur.card.a)).font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .glassCard(cornerRadius: 22)
                gradeRow(cur.card, grades: [.again, .good])
            }
        }
    }

    private func feedback(_ given: String, _ correct: String) -> String {
        if given.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Nic nie wpisano." }
        let s = Store.similarity(given, correct)
        if s >= 0.7 { return "Bardzo dobrze. Masz większość kluczowych słów." }
        if s >= 0.4 { return "Częściowo. Sprawdź, czego brakowało." }
        return "Porównaj z poprawną odpowiedzią."
    }

    private func gradeRow(_ card: Card, grades: [Grade]) -> some View {
        HStack(spacing: 8) {
            ForEach(grades, id: \.self) { g in
                Button {
                    answer(g)
                } label: {
                    VStack(spacing: 2) {
                        Text(g.label).font(.subheadline.weight(.semibold))
                        Text(store.preview(card, g)).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                }
                .buttonStyle(.bordered)
                .tint(tint(g))
            }
        }
    }

    private func tint(_ g: Grade) -> Color {
        switch g {
        case .again: return .red
        case .hard: return .orange
        case .good: return .green
        case .easy: return .accentColor
        }
    }

    private func resetCard() {
        flipped = false
        picked = nil
        typed = ""
        checked = false
        drag = 0
    }

    private func prepare() {
        guard let cur = current else {
            choices = []
            return
        }
        let others = Array(Set(store.allAnswers()).subtracting([cur.card.a]))
        if others.isEmpty {
            choices = []
            return
        }
        choices = ([cur.card.a] + Array(others.shuffled().prefix(3))).shuffled()
    }

    private func answer(_ g: Grade) {
        guard let r = queue.first else { return }
        store.grade(r, g)
        queue.removeFirst()
        done += 1
        if g == .again {
            again += 1
            if !retried.contains(r.card) {
                retried.insert(r.card)
                queue.append(r)
                total += 1
            }
        }
        resetCard()
        prepare()
    }
}
