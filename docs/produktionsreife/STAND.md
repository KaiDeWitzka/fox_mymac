# Kampagnenstand fox_mymac

- **Stand:** `main` bei PR #18. Fertig: MVP (#1), W1 (#2), #3, Fixes (#4), W2 (#5–#9), W3 (#11), W4 A2 (#13), W5 Sicherheit (#14), W6 Ruhezustand/Wartung (#16), W7 Abfälle A14–A16 (#17) + W7-Funde gefixt (#19: Docker-Datenordner und `~/.cache` als Ganzes raus, Xcode-Archives eigene Kategorie mit Warnung/Einzelauswahl). Design-Auftrag UI-v2 liegt in `docs/design/ui-v2.md` (PR #18). Repo **public**, Historie auditiert, Lizenz MIT.
- **W1–W7 Kernpunkte:** osascript nur argv; Löschen nur in den Papierkorb innerhalb erlaubter Ordner; CI-Gate `swift build && swift test` auf macos-latest; App-Paket (`build/fox_mymac.app`, Bundle-ID `dev.fox.foxmymac`); Parser/Command-Builder als reine, getestete Module in `FoxMymacCore` (SystemOutputParsing, SecurityParsing, SleepParsing, MaintenanceCommands, CleanupCatalog).
- **Wellen-Planung (ab W8):**
  - **W8 (laufend, Branch `vibe/w8-undo-dd12cc`) – D-NEU „Rückgängig“ (entschieden von Kai, aus PR #18):** Papierkorb-Aktionen in Speicher/Downloads/Logs/Aufräumen ohne Rückfrage-Dialog; danach Toast „… in den Papierkorb gelegt · Rückgängig“; ⌘Z und Bearbeiten › Widerrufen funktionieren; Wiederherstellen überschreibt nie (Meldung bei Konflikt/leerer Papierkorb). W1-Regel „Rückfrage vor dem Löschen“ damit **abgelöst**. Rückfrage bleibt bei irreversiblen Aktionen (E32 Finder/Dock-Neustart, simctl, brew cleanup, Docker, Admin/C9).
  - **W9 (gemerged, PR #24):** UI-v2 UI-a – Fox-Orange/Statusfarben, Seitenleiste mit 3 Gruppen + nativer Auswahl, Sicherheit mit Erweiterungen & Start-Objekten + Inspector.
  - **W10 (laufend, Branch `vibe/w10-ui-b-dd12cc`) – UI-v2 UI-b:** Übersicht mit Befunden (`Finding`-Modell in FoxMymacCore, Gruppierung/Sortierung testbar), Gruppen „Braucht dich“/„Kann weg“/„In Ordnung“, je Befund eine Aktion; Zustandstabelle (Backup/Akku „noch nicht geprüft“); „Alles prüfen“ + „zuletzt geprüft“.
  - **W10 – UI-v2 UI-b:** Übersicht mit Befunden nach Dringlichkeit als eigenes Modell in `FoxMymacCore` (Sortierung testbar), Zustandstabelle, Lade-/Leer-/Fehler-Zustände in allen Ansichten. Abnahme: CI grün, Screenshots hell+dunkel pro PR, VoiceOver-Prüfung, Doku aktuell.
  - **Danach laut Kai-Reihenfolge:** 4. Diagnose (D25–D29) → 5. Admin-Aktionen & C9 zuletzt.
- **Getroffene Entscheidungen:** Repo public, ein Repo; SwiftUI via Swift Package, macOS 14+, @Observable; Login-Items via osascript (nur argv); Löschen in den Papierkorb, seit W8 mit Rückgängig statt Rückfrage; Apple-Garantie nur als Link; Update-Check manuell; App immer als Paket starten (nicht `swift run`); Gate = CI auf macos-latest.
- **W11 (laufend, Branch `vibe/w11-diagnose-dd12cc`) – Diagnose:** D25 SMART/verifyVolume (nur lesend, Reparatur-Hinweis), D26 Absturzberichte gruppiert, D27 tmutil, D29 Akku (nur mit Batterie); Parser in FoxMymacCore mit Tests; neuer Sidebar-Eintrag "Diagnose". D28 (Systembericht-Export) folgt separat.
- **Fortsetzungsschritte:** W10-PR mergen, CI watch; lokaler Nachtest je Welle durch Kai; danach Diagnose (D25–D29), dann Admin & C9.

Ein frischer Kontext muss daraus weiterarbeiten können, ohne das Sitzungsprotokoll zu lesen
(siehe UEBERGABE 9.8).
