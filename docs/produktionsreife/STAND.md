# Kampagnenstand fox_mymac

- **Stand:** MVP (PR #1), W1 (PR #2), PR #3, Fixes (PR #4), W2 (PR #5–#9) auf `main`. Repo ist **public**. W3 gestartet auf `vibe/w3-dd12cc`.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **W2 (abgeschlossen, PR #5–#9):** `.gitignore`; Scans laufen nebenläufig (`Task.detached`, UI blockiert nicht); Login-Items mit Automation-Hinweis statt Accessibility; Seriennummer-Fallback-Kette (JSON → ioreg → Klartext); freier Speicher über `volumeAvailableCapacityForImportantUsage` (Finder-kompatibel inkl. purgeable); P/E-Kern-Aufteilung in der Prozessor-Karte; Modell-Karte (Name + Mac16,10) statt Grafik-Karte; Update-Check im Dashboard (`softwareupdate -l`, manuell); Sidebar als klickbare Button-Rows.
- **Nächste Welle:** W4 – A2 Downloads aufräumen (Branch `vibe/w4-a2-dd12cc`): DownloadsCleaner + DownloadsView, Papierkorb via SafeDeleter.
- **Offene Fragen:** Welche Use Cases in W3 priorisieren? App-Bundle ja/nein?
- **Getroffene Entscheidungen:** Repo public mit einem Repo; Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben öffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Update-Check nur manuell ausgelöst; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** Kai merged PR für W2-Abschluss (Dokumente); lokaler Nachtest W2 (Sidebar klickbar, Speicherwert, Automation-Hinweis); danach Go für W3.
- **W2 (Branch `vibe/w2d-dd12cc`):** Speicher ueber volumeAvailableCapacityForImportantUsage (inkl. purgeable, Finder-kompatibel), P/E-Kerne via hw.perflevel*, Modellkarte (Name + Mac16,10) statt Grafik-Karte, OS nicht mehr in der Seriennummer-Karte.
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren?
- **Getroffene Entscheidungen:** Repo public mit einem Repo (kein Dauer-Abgleich); Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben oeffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **W3 (laufend, Branch `vibe/w3-dd12cc`):** Regressionstests für die W2-Parser als reines Modul `SystemOutputParsing` in FoxMymacCore (8 Tests); App-Paket (`App/Info.plist` + `scripts/build-app.sh` → `build/fox_mymac.app`) für Automation-Berechtigung; CHANGELOG-Format korrigiert (PR #10). Danach eigene Welle: A2 Downloads aufräumen.
- **Fortsetzungsschritte:** PR #10 (W2-Abschluss) und W3-PR mergen, CI watch; lokaler Nachtest (App-Paket starten, Automation für fox_mymac erteilen, Sidebar, Speicherwert); danach Go für A2.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
