# Kampagnenstand fox_mymac

- **Stand:** MVP (PR #1) und W1 (PR #2) auf `main`. Repo ist privat, bis Kai es veröffentlicht.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **Nächste Welle:** W2 – nach Go von Kai. Kandidaten: (1) `system_profiler -json` liefert ein Dictionary, Chip/Seriennummer/GPU bleiben leer; (2) Scans blockieren den Main Thread (Swift-6-Warnungen zu `makeIterator` in async); (3) Login-Items brauchen Automation- statt Accessibility-Berechtigung; (4) Sidebar-Auswahl: `Section.id` ist `String`, die Auswahl ist `Section`.
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren? Self-hosted Runner auf Kais Mac (eigener Benutzer) als Gate, solange das Repo privat ist?
- **Veröffentlichen (erst auf Ansage von Kai):** (1) Historie nach Geheimnissen und echten Daten durchsuchen; (2) entscheiden, ob `docs/produktionsreife/` und `CLAUDE.md` öffentlich werden; (3) Lizenz festlegen, README für Außenstehende überarbeiten; (4) Self-hosted Runner vorher abmelden; (5) Repo umschalten oder, falls die Testhistorie nicht öffentlich sein soll, frisches öffentliches Repo mit einem sauberen Commit. Danach CI auf GitHub-Runnern (öffentlich kostenlos).
- **Getroffene Entscheidungen:** erst privat testen, später öffentlich (ein Repo, kein Dauer-Abgleich privat/öffentlich); SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb, kein endgültiges Löschen in der App (W1, rückgängig machbar); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** W1 manuell auf dem Mac prüfen (Login-Item mit Sonderzeichen, App hinzufügen, Papierkorb, VoiceOver), sobald der Zugriff über die Desktop-App steht; danach Go für W2.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
