# Kampagnenstand fox_mymac

- **Stand:** MVP (PR #1), W1 (PR #2), PR #3, Fixes (PR #4) auf `main`. Repo ist **public** (Rulesets + Security eingerichtet, Audit der History ergab keine Secrets/echten Daten). W2 gestartet auf `vibe/w2-dd12cc`.
- **W1 (Sicherheit):** osascript-Werte nur als argv, Löschen nur in den Papierkorb innerhalb erlaubter Ordner, Rückfrage vor dem Löschen, CI repariert (erster echter Build).
- **W2 (laufend):** `.gitignore` (.build/, .DS_Store, xcuserdata) gegen oeffentliches Repo. Bereits erledigt durch PR #4: system_profiler-JSON robust geparst (Kandidat 1), Log-Scan Swift-6-kompatibel (Kandidat 2, weiterhin auf dem Main Thread – Aufschub moeglich). Offen: (2b) Scans vom Main Thread entkoppeln; (3) Login-Items brauchen Automation- statt Accessibility-Berechtigung; (4) Sidebar-Auswahl (`Section.id` ist String, Auswahl ist Section) – lokaler Nachtest durch Kai.
- **Offene Fragen:** App-Bundle (Info.plist, Signatur) statt reinem `swift run`? Weitere Use Cases (A2, B6, C9 …) priorisieren?
- **Getroffene Entscheidungen:** Repo public mit einem Repo (kein Dauer-Abgleich); Historie auditiert und sauber; Lizenz MIT; `docs/produktionsreife/` und `CLAUDE.md` bleiben oeffentlich; SwiftUI via Swift Package; macOS 14+; @Observable; Login-Items via osascript, Werte nur als argv (W1); Löschen nur in den Papierkorb (W1); Apple-Garantie nur als Link; Gate = CI `swift build && swift test` auf macos-15.
- **Fortsetzungsschritte:** W2-PR offen (Draft), CI watch; dann lokaler Nachtest W2 durch Kai (Sidebar-Auswahl, Automation-Berechtigung), danach Go für W3.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
