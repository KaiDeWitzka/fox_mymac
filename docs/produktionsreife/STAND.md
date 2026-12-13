# Kampagnenstand fox_mymac

- **Stand:** MVP auf `main` (PR #1). W1 auf `vibe/mymac-w1-sicher`, Draft-PR offen, wartet auf Review/Merge durch Kai.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **Nächste Welle:** W2 – nach Go von Kai. Kandidaten: (1) `system_profiler -json` liefert ein Dictionary, Chip/Seriennummer/GPU bleiben leer; (2) Scans blockieren den Main Thread (Swift-6-Warnungen zu `makeIterator` in async); (3) Login-Items brauchen Automation- statt Accessibility-Berechtigung; (4) Sidebar-Auswahl: `Section.id` ist `String`, die Auswahl ist `Section`.
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren?
- **Getroffene Entscheidungen:** SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb, kein endgültiges Löschen in der App (W1, rückgängig machbar); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** PR von W1 prüfen und mergen (Kai), danach Go für W2.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
