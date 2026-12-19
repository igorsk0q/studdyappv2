import SwiftUI

struct NotesView: View {
    @Environment(Store.self) private var store
    @State private var search = ""
    @State private var showAdd = false

    private var filtered: [Note] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.data.notes }
        return store.data.notes.filter { n in
            (n.title + " " + n.cards.map(\.q).joined(separator: " ")).lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.subjects, id: \.self) { s in
                    let list = filtered.filter { $0.subject == s }
                    if !list.isEmpty {
                        Section(s) {
                            ForEach(list) { n in
                                NavigationLink(value: n.id) { row(n) }
                            }
                            .onDelete { offsets in
                                for i in offsets { store.deleteNote(list[i].id) }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Notatki")
            .searchable(text: $search, prompt: "Szukaj")
            .navigationDestination(for: UUID.self) { id in
                NoteDetailView(noteID: id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) { AddNoteView() }
            .overlay {
                if store.data.notes.isEmpty {
                    ContentUnavailableView("Brak notatek", systemImage: "doc.text",
                                           description: Text("Dodaj fiszki przyciskiem +."))
                }
            }
        }
    }

    private func row(_ n: Note) -> some View {
        let due = n.cards.filter { $0.isDue && !$0.q.isEmpty }.count
        return VStack(alignment: .leading, spacing: 4) {
            Text(n.title).font(.headline)
            Text("\(n.cards.count) fiszek" + (due > 0 ? " · \(due) do powtórki" : ""))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct NoteDetailView: View {
    @Environment(Store.self) private var store
    let noteID: UUID
    @State private var session: StudySession?

    var body: some View {
        @Bindable var store = store
        if let idx = store.data.notes.firstIndex(where: { $0.id == noteID }) {
            Form {
                Section("Notatka") {
                    TextField("Tytuł", text: $store.data.notes[idx].title)
                    TextField("Przedmiot", text: $store.data.notes[idx].subject)
                }
                Section {
                    Button("Ćwicz tę notatkę") {
                        let refs = store.data.notes[idx].cards
                            .filter { !$0.q.isEmpty && !$0.a.isEmpty }
                            .map { Ref(note: noteID, card: $0.id) }
                        session = StudySession(refs: refs, mode: store.data.settings.mode)
                    }
                }
                Section("Fiszki (\(store.data.notes[idx].cards.count))") {
                    ForEach(store.data.notes[idx].cards.indices, id: \.self) { ci in
                        VStack(alignment: .leading, spacing: 6) {
                            TextField("Pytanie", text: $store.data.notes[idx].cards[ci].q, axis: .vertical)
                            TextField("Odpowiedź", text: $store.data.notes[idx].cards[ci].a, axis: .vertical)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { store.data.notes[idx].cards.remove(atOffsets: $0) }
                    Button("Dodaj fiszkę", systemImage: "plus") {
                        store.data.notes[idx].cards.append(Card(q: "Nowe pytanie", a: "Odpowiedź"))
                    }
                }
                Section {
                    Button("Usuń notatkę", role: .destructive) { store.deleteNote(noteID) }
                }
            }
            .navigationTitle(store.data.notes[idx].title)
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $session) { s in
                StudyView(refs: s.refs, mode: s.mode)
            }
        } else {
            ContentUnavailableView("Notatka nie istnieje", systemImage: "questionmark")
        }
    }
}

struct AddNoteView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var subject = ""
    @State private var title = ""
    @State private var text = ""

    private var cards: [Card] { Store.parse(text) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Przedmiot") {
                    TextField("np. Biologia", text: $subject)
                    if !store.subjects.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(store.subjects, id: \.self) { s in
                                    Button(s) { subject = s }.buttonStyle(.bordered)
                                }
                            }
                        }
                    }
                }
                Section("Tytuł") {
                    TextField("np. Fotosynteza", text: $title)
                }
                Section {
                    TextEditor(text: $text).frame(minHeight: 180)
                } header: {
                    Text("Fiszki")
                } footer: {
                    Text("Jedna linia to jedna fiszka, w formacie: pytanie | odpowiedź")
                }
                if !cards.isEmpty {
                    Section("Podgląd: \(cards.count)") {
                        ForEach(cards.prefix(3)) { c in
                            VStack(alignment: .leading) {
                                Text(c.q).bold()
                                Text(c.a).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Nowe fiszki")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") { save() }.disabled(cards.isEmpty)
                }
            }
        }
    }

    private func save() {
        let s = subject.trimmingCharacters(in: .whitespaces)
        let t = title.trimmingCharacters(in: .whitespaces)
        let note = Note(subject: s.isEmpty ? "Ogólne" : s,
                        title: t.isEmpty ? "Notatka" : t,
                        cards: cards)
        store.data.notes.insert(note, at: 0)
        dismiss()
    }
}
