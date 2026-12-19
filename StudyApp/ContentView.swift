import SwiftUI

struct ContentView: View {
    @Environment(Store.self) private var store

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Dziś", systemImage: "house") }
            NotesView()
                .tabItem { Label("Notatki", systemImage: "books.vertical") }
            SettingsView()
                .tabItem { Label("Ustawienia", systemImage: "gearshape") }
        }
        .preferredColorScheme(scheme)
        .onChange(of: store.data) { _, _ in
            store.save()
        }
    }

    private var scheme: ColorScheme? {
        switch store.data.settings.theme {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}
