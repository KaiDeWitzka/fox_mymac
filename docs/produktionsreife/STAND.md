# Kampagnenstand fox_mymac

- **Stand:** W2 abgeschlossen und auf `main` (PR #5–#9, `1036cf8`). Repo ist **public** (Rulesets + Security eingerichtet, Audit der History ergab keine Secrets/echten Daten).
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **W2 (abgeschlossen, PR #5–#9):** `.gitignore`; Scans laufen nebenläufig (`Task.detached`, UI blockiert nicht); Login-Items mit Automation-Hinweis statt Accessibility; Seriennummer-Fallback-Kette (JSON → ioreg → Klartext); freier Speicher über `volumeAvailableCapacityForImportantUsage` (Finder-kompatibel inkl. purgeable); P/E-Kern-Aufteilung in der Prozessor-Karte; Modell-Karte (Name + Mac16,10) statt Grafik-Karte; Update-Check im Dashboard (`softwareupdate -l`, manuell); Sidebar als klickbare Button-Rows.
- **Nächste Welle:** W3 – nach Go von Kai. Kandidaten: A2 Downloads aufräumen, B6 Launch Agents/Daemons prüfen, C9 Berechtigungen/Dateisystem-Check, App-Bundle (Info.plist, Signatur) statt reinem `swift run`.
- **Offene Fragen:** Welche Use Cases in W3 priorisieren? App-Bundle ja/nein?
- **Getroffene Entscheidungen:** Repo public mit einem Repo; Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben öffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Update-Check nur manuell ausgelöst; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** Kai merged PR für W2-Abschluss (Dokumente); lokaler Nachtest W2 (Sidebar klickbar, Speicherwert, Automation-Hinweis); danach Go für W3.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
