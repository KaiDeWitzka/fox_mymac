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
