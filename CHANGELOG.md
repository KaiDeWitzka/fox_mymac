# Changelog

Alle nennenswerten Änderungen an fox_mymac. Format nach
[Keep a Changelog](https://keepachangelog.com/de/1.1.0/).

## [Unreleased]

### Sicherheit

- Login-Items: Namen und App-Pfade werden osascript nur noch als Argumente übergeben und nicht mehr
  in den AppleScript-Text eingesetzt. Ein präparierter Name konnte vorher beliebige Shell-Befehle
  ausführen (W1).
- Login-Items: Hinzufügen nimmt nur absolute Pfade auf ein `.app`-Bundle an (W1).
- Caches und Log-Dateien werden in den Papierkorb gelegt statt endgültig gelöscht, und nur Pfade
  unterhalb der jeweiligen Ordner werden angefasst (W1).

### Geändert

- Löschen von Caches und Log-Dateien fragt vorher nach (mit Größe) (W1).
- Ein Fehler beim Löschen bricht nicht mehr ab; alle ausgewählten Dateien werden versucht und
  Fehler in der Statuszeile gemeldet. Die Liste zeigt danach nur noch, was wirklich noch da ist (W1).
- Log-Dateien mit 0 Byte lassen sich jetzt auch auswählen und löschen (W1).
- Fachlogik liegt im neuen Ziel `FoxMymacCore` mit Tests (`swift test`) (W1).

### Behoben

- CI lief nie: `macos-14` wurde sofort abgebrochen. Jetzt `macos-15` mit `swift build` und
  `swift test` (W1).
- `import Observation` in den Services ergänzt (W1).

### Geändert (W2)

- Speicher- und Log-Scans laufen nebenläufig; die Oberfläche blockiert während des Scans nicht mehr.
- Login-Items: Accessibility-Check entfernt, stattdessen Hinweis auf Automation-Berechtigung
  (Datenschutz & Sicherheit → Automation → System Events).
- Übersicht: Prozessor-Karte zeigt Kernaufteilung (Leistung/Effizienz), Modell-Karte mit
  Modellname und Identifikation (z. B. Mac16,10) ersetzt die Grafik-Karte, Seriennummer ohne
  OS-Angabe, Betriebssystem-Karte mit macOS-Version und Update-Status.
- Sidebar-Einträge sind direkt klickbar.
- `.gitignore` ergänzt (`.build/`, `.DS_Store`, `*.xcuserdata/`).

### Behoben (W2)

- Seriennummer blieb leer: Fallback-Kette system_profiler JSON → ioreg → Klartext
  („Serial Number (system)“).
- Freier Speicher stimmte nicht mit Finder überein: jetzt
  `volumeAvailableCapacityForImportantUsage` (inkl. purgeable Space).
- Grafikname blieb auf neueren macOS leer: Klartext-Fallback „Chipset Model:“.
- Button „Nach Updates suchen“ im Dashboard prüft verfügbare macOS-Updates (`softwareupdate -l`,
  manuell ausgelöst).
