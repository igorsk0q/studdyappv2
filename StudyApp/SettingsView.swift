import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(Store.self) private var store
    @State private var importText = ""
    @State private var confirmWipe = false
    @State private var message: String?

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Wygląd") {
                    Picker("Motyw", selection: $store.data.settings.theme) {
                        Text("Jak w telefonie").tag("system")
                        Text("Jasny").tag("light")
                        Text("Ciemny").tag("dark")
                    }
                }
                Section("Nauka") {
                    Stepper("Nowych fiszek dziennie: \(store.data.settings.newPerDay)",
                            value: $store.data.settings.newPerDay, in: 5...50, step: 5)
                    Picker("Domyślny tryb", selection: $store.data.settings.mode) {
                        ForEach(StudyMode.allCases) { Text($0.title).tag($0) }
                    }
                }
                Section {
                    Button("Kopiuj dane do schowka") {
                        UIPasteboard.general.string = store.exportJSON()
                        message = "Skopiowano dane."
                    }
                    TextField("Wklej tutaj zapis", text: $importText, axis: .vertical)
                        .lineLimit(2...5)
                    Button("Importuj") {
                        if let n = store.importJSON(importText) {
                            message = "Zaimportowano notatki: \(n)."
                            importText = ""
                        } else {
                            message = "To nie wygląda na zapis z tej aplikacji."
                        }
                    }
                    .disabled(importText.isEmpty)
                } header: {
                    Text("Kopia zapasowa")
                } footer: {
                    Text("Kopiowanie zapisuje wszystkie dane. Import dodaje notatki do obecnych.")
                }
                Section("Dane") {
                    Button("Dodaj przykład") {
                        store.addSample()
                        message = "Dodano przykład."
                    }
                    Button("Usuń wszystkie dane", role: .destructive) {
                        confirmWipe = true
                    }
                }
                if let message {
                    Section { Text(message).foregroundStyle(.secondary) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Ustawienia")
            .confirmationDialog("Usunąć wszystkie dane?", isPresented: $confirmWipe, titleVisibility: .visible) {
                Button("Usuń", role: .destructive) { store.wipe() }
            }
        }
    }
}
