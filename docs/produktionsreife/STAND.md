# Kampagnenstand fox_mymac

- **Stand:** MVP (PR #1), W1 (PR #2), PR #3, Fixes (PR #4), W2 (PR #5–#9) auf `main`. Repo ist **public**. W3 gestartet auf `vibe/w3-dd12cc`.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **W2 (abgeschlossen, PR #5–#9):** `.gitignore`; Scans laufen nebenläufig (`Task.detached`, UI blockiert nicht); Login-Items mit Automation-Hinweis statt Accessibility; Seriennummer-Fallback-Kette (JSON → ioreg → Klartext); freier Speicher über `volumeAvailableCapacityForImportantUsage` (Finder-kompatibel inkl. purgeable); P/E-Kern-Aufteilung in der Prozessor-Karte; Modell-Karte (Name + Mac16,10) statt Grafik-Karte; Update-Check im Dashboard (`softwareupdate -l`, manuell); Sidebar als klickbare Button-Rows.
- **Nächste Welle:** W4 – A2 Downloads aufräumen (Branch `vibe/w4-a2-dd12cc`): DownloadsCleaner + DownloadsView, Papierkorb via SafeDeleter.
- **Offene Fragen:** Welche Use Cases in W3 priorisieren? App-Bundle ja/nein?
- **Getroffene Entscheidungen:** Repo public mit einem Repo; Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben öffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Update-Check nur manuell ausgelöst; Gate = CI `swift build && swift test` auf macos-15.
- **W6 (laufend, Branch `vibe/w6-dd12cc`):** Ruhezustand & Wartung – B19 (pmset assertions/log, nur lesend), E30 LaunchServices, E31 QuickLook-Cache, E32 Finder/Dock-Neustart (mit Rueckfrage). Parser/Command-Builder als `SleepParsing`/`MaintenanceCommands` in FoxMymacCore mit Tests.
- **W7 (laufend, Branch `vibe/w7-dd12cc`):** Speicher/Abfälle – A14 Xcode/Simulator, A15 Paketmanager/Container-Caches, A16 iPhone-Backups; Kategorien als `CleanupCatalog` in FoxMymacCore (Pfad-Validierung + Tests), Papierkorb via SafeDeleter; neuer Sidebar-Eintrag "Abfälle".
- **Fortsetzungsschritte:** Kai merged PR für W2-Abschluss (Dokumente); lokaler Nachtest W2 (Sidebar klickbar, Speicherwert, Automation-Hinweis); danach Go für W3.
- **W2 (Branch `vibe/w2d-dd12cc`):** Speicher ueber volumeAvailableCapacityForImportantUsage (inkl. purgeable, Finder-kompatibel), P/E-Kerne via hw.perflevel*, Modellkarte (Name + Mac16,10) statt Grafik-Karte, OS nicht mehr in der Seriennummer-Karte.
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren?
- **Getroffene Entscheidungen:** Repo public mit einem Repo (kein Dauer-Abgleich); Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben oeffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **W3 (gemerged, PR #11):** Regressionstests für die W2-Parser (`SystemOutputParsing` in FoxMymacCore); App-Paket (`App/Info.plist` + `scripts/build-app.sh` → `build/fox_mymac.app`); Chip-Fallback.
- **W4 (PR #13 offen):** A2 Downloads aufräumen.
- **W5 (laufend, Branch `vibe/w5-dd12cc`):** Sicherheitsübersicht nur lesend – C21 (FileVault/Firewall/Gatekeeper/SIP/Auto-Updates/Bildschirmsperre als Ampel mit Einstellungs-Links), C22 (Profile/MDM), C23 (Systemerweiterungen), C24 (XProtect-Stand), B6 (Launch Agents/Daemons, nur lesend). Parser als `SecurityParsing` in FoxMymacCore mit Tests.
- **Wellen-Reihenfolge nach App-Paket (festgelegt von Kai):** 1. Sicherheitsübersicht (C21–C24, B6 lesend) → 2. Ruhezustand & Wartungsknöpfe → 3. Speicher (A14–A18) → 4. Diagnose (D…) → 5. Admin-Aktionen & C9 zuletzt.
- **W6 (laufend, Branch `vibe/w6-dd12cc`):** Ruhezustand & Wartung – B19 (pmset assertions/log, nur lesend), E30 LaunchServices, E31 QuickLook-Cache, E32 Finder/Dock-Neustart (mit Rueckfrage). Parser/Command-Builder als `SleepParsing`/`MaintenanceCommands` in FoxMymacCore mit Tests.
- **W7 (laufend, Branch `vibe/w7-dd12cc`):** Speicher/Abfälle – A14 Xcode/Simulator, A15 Paketmanager/Container-Caches, A16 iPhone-Backups; Kategorien als `CleanupCatalog` in FoxMymacCore (Pfad-Validierung + Tests), Papierkorb via SafeDeleter; neuer Sidebar-Eintrag "Abfälle".
- **Fortsetzungsschritte:** PR #13 und W5-PR mergen, CI watch (Runner teils langsam/15-Min-Timeout beobachtet); lokaler Nachtest Sicherheit/Sidebar; dann W6 (Ruhezustand & Wartung).

- **W7-Funde (PR #19):** Docker-Datenordner und `~/.cache` als Ganzes aus dem Aufräum-Katalog entfernt, Xcode-Archive als eigene Kategorie mit Warnung und Einzelauswahl.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
