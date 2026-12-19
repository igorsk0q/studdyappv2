# StudyApp

Aplikacja do nauki z własnych fiszek: wpisujesz pytania i odpowiedzi, a aplikacja planuje powtórki, pokazuje quiz i tryb pisania, a także postęp i serię dni. Nie wymaga klucza API.

## Format fiszek
Jedna linia to jedna fiszka: `pytanie | odpowiedź`.

## Build IPA dla AltStore (bez konta Apple Developer)
1. Wrzuć zawartość tego folderu do repozytorium na GitHub.
2. W Codemagic dodaj repozytorium i uruchom workflow `IPA dla AltStore`.
3. Pobierz `StudyApp.ipa` z artefaktów builda.

Instalacja przez AltStore: patrz instrukcja w rozmowie. Z darmowym Apple ID apka wygasa po 7 dniach i trzeba ją odświeżyć w AltStore.

## Uwagi
- Kod nie był kompilowany przed przekazaniem. Jeśli build się wywali, wklej log z Codemagic.
- Dane zapisują się w pliku `studyapp.json` na telefonie.
- Liquid Glass działa na iOS 26 i nowszym, starsze systemy dostają materiał.

## Struktura
- `StudyAppApp.swift` – start aplikacji
- `Models.swift` – karty, notatki, tryby, ustawienia
- `Store.swift` – zapis, planowanie powtórek, statystyki, kopia zapasowa
- `ContentView.swift` – zakładki i motyw
- `HomeView.swift` – ekran Dziś
- `NotesViews.swift` – lista notatek, edycja, dodawanie
- `StudyView.swift` – sesja nauki (fiszki, quiz, pisanie)
- `SettingsView.swift` – ustawienia
- `Glass.swift` – efekt Liquid Glass z zapasowym wyglądem
