# Kampagnenstand fox_mymac

- **Stand:** MVP (PR #1), W1 (PR #2), PR #3, Fixes (PR #4) auf `main`. Repo ist **public** (Rulesets + Security eingerichtet, Audit der History ergab keine Secrets/echten Daten). W2 gestartet auf `vibe/w2-dd12cc`.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **W2 (laufend, Branch `vibe/w2b-dd12cc`):** Scans nebenläufig, Automation-Hinweis, .gitignore (PR #5). Neu nach Mac-Test: Seriennummer mit Fallback-Kette (JSON -> ioreg -> Klartext-system_profiler), freier Speicher ueber volumeAvailableCapacity (Finder-kompatibel), OS-Karte + Update-Check (softwareupdate -l, manuell ausloesbar) im Dashboard, Sidebar mit listStyle(.sidebar). Scans (Disk/Log) laufen per `Task.detached` nicht mehr auf dem Main Thread; Login-Items ohne Accessibility-Check, stattdessen Automation-Hinweis (Datenschutz & Sicherheit → Automation → System Events). Offen: Sidebar-Auswahl lokal auf dem Mac nachtesten (Kandidat 4).
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren?
- **Getroffene Entscheidungen:** Repo public mit einem Repo (kein Dauer-Abgleich); Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben oeffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** W2-PR offen (Draft), CI watch; dann lokaler Nachtest W2 durch Kai (Sidebar-Auswahl, Automation-Berechtigung), danach Go für W3.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
