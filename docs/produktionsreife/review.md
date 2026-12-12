# review.md — Review-Runde 1 (W1)

- **Status:** `offen`
- **Autor (Claude):** Branch `vibe/mymac-w1-sicher`, Diff `d29e624..9f16bdf` (2 Commits: Tests zuerst, dann Fix)
- **Umfang:** AppleScript-Injection bei Login-Items (`Sources/FoxMymacCore/LoginItemScripts.swift`,
  `Osascript.swift`), sicheres Löschen über Papierkorb mit erlaubten Wurzeln
  (`Sources/FoxMymacCore/SafeDeleter.swift`, `Services/LogCleaner.swift`, `Services/DiskScanner.swift`),
  Rückfragedialoge (`Views/LogsView.swift`, `Views/StorageView.swift`), CI-Reparatur.
- **Prüfbefehle:** `swift build && swift test` (CI `macos-15`). Vorher-Lauf: CI 49029538803, 10 von 14
  Tests rot. Nachher-Lauf: CI 49029676840, 14 von 14 grün.
- **Offene Fragen:**
  - Manuell auf dem Mac zu prüfen (nicht automatisierbar): Login-Item mit Sonderzeichen im Namen
    entfernen, App hinzufügen, Cache und Logs löschen und im Papierkorb wiederfinden, Dialoge mit
    VoiceOver.
  - Zwei Commits statt einem je Welle, weil es in der Sandbox kein Swift gibt und der Vorher-Lauf nur
    über die CI belegbar war. Beim Merge squashen?
  - Kein unabhängiger Advisor gelaufen (9.6): Diff wurde vom Autor kalt neu gelesen. Unabhängige
    Prüfung durch Kai oder eine zweite KI empfohlen.

## Antwort des Reviewers

`<APPROVED>` oder Nacharbeitsliste mit `Datei:Zeile`, was falsch ist, woran man es sieht.

## Ergebnis (Autor)

- `<umgesetzte Punkte / abgelehnte Punkte mit schriftlicher Begründung — landet zusätzlich in ARCHIV.md>`
