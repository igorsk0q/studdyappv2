import SwiftUI

struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var session: StudySession?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hero
                    stats
                    chart
                    subjects
                }
                .padding()
            }
            .background(AppBackground())
            .navigationTitle("Dziś")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Label("\(store.data.streakDays)", systemImage: "flame.fill")
                        .foregroundStyle(.orange)
                }
            }
            .fullScreenCover(item: $session) { s in
                StudyView(refs: s.refs, mode: s.mode)
            }
        }
    }

    private var hero: some View {
        let due = store.dueRefs()
        return VStack(alignment: .leading, spacing: 12) {
            if store.data.notes.isEmpty {
                Text("Dodaj pierwsze fiszki").font(.title2.bold())
                Text("W zakładce Notatki wpisz pytania i odpowiedzi.")
                    .foregroundStyle(.secondary)
            } else if due.isEmpty {
                Text("Na dziś wszystko powtórzone").font(.title2.bold())
                Button("Powtórz wszystko") {
                    session = StudySession(refs: store.allRefs(), mode: store.data.settings.mode)
                }
                .buttonStyle(.bordered)
            } else {
                Text("\(due.count)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                Text(due.count == 1 ? "fiszka czeka na powtórkę" : "fiszek czeka na powtórkę")
                    .foregroundStyle(.secondary)
                HStack {
                    ForEach(StudyMode.allCases) { m in
                        Button(m.title) { session = StudySession(refs: due, mode: m) }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassCard(cornerRadius: 28)
    }

    private var stats: some View {
        let w = store.week()
        let acc = w.reviews == 0 ? "—" : "\(Int((Double(w.good) / Double(w.reviews) * 100).rounded()))%"
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statTile("\(store.allRefs().count)", "fiszek")
            statTile("\(store.masteredCount())", "opanowanych")
            statTile("\(w.reviews)", "powtórek w 7 dni")
            statTile(acc, "skuteczność")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.title.bold())
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    private var chart: some View {
        let values = store.reviewsLast(days: 14)
        let maxV = max(1, values.max() ?? 1)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Powtórki w ostatnich 14 dniach").font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(values.enumerated()), id: \.offset) { _, v in
                    Capsule()
                        .fill(Color.accentColor.opacity(0.7))
                        .frame(height: max(4, CGFloat(v) / CGFloat(maxV) * 70))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 80)
        }
        .padding(16)
        .glassCard(cornerRadius: 20)
    }

    private var subjects: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !store.subjects.isEmpty {
                Text("Przedmioty").font(.headline)
            }
            ForEach(store.subjects, id: \.self) { s in
                let cards = store.notes(in: s).flatMap { $0.cards }
                let m = cards.filter { $0.isMastered }.count
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(s).font(.body.weight(.semibold))
                        Spacer()
                        Text("\(m) z \(cards.count)").foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(m), total: Double(max(cards.count, 1)))
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 20)
            }
        }
    }
}
