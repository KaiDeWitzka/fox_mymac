# Changelog

Alle nennenswerten Änderungen an fox_mymac. Format nach
[Keep a Changelog](https://keepachangelog.com/de/1.1.0/).

## [1.2.0]

### Hinzugefuegt

- Verdachts-Check (nur lesend, keine Netzanfragen): cron/periodic, Quarantaene-Attribute auf Downloads,
  unsignierte Start-Agents; eigene Ansicht „Verdacht“ plus Befunde in der Uebersicht.
- Systembericht exportieren: Markdown-Bericht (Systeminfo + Sicherheits-Check) als Text-Datei,
  Seriennummer standardmaessig weggelassen.
- Ressourcenfresser: Top 10 Prozesse nach CPU/RAM in der Diagnose (nur lesend).
- Lokale Time-Machine-Snapshots: nur lesend auflisten mit Erklaerung, warum der Speicher voll wirken kann.
- KI-Modelldateien (LM Studio, Hugging Face) als eigene Aufräum-Kategorie, einzeln in den Papierkorb.
- Versteckte Einstellungen (Bildschirmfotos, Finder, Dock, .DS_Store auf Netzlaufwerken) mit gespeichertem
  Ursprungswert und Zurücksetzen – einzeln oder alle.
- Speicher: externes Laufwerk als Sparziel; Aufräumplan nach Risiko sortiert, ohne Doppelzaehlung;
  externe Laufwerke ohne Admin-Befehl messen; verweigerte Laufwerke werden erkannt und erklaert.
- Diagnose: Backups nach Art und Geraet; SMART, XProtect und Akku werden richtig ausgelesen;
  Backup-Laufwerk wird vor der Pruefung abgefragt.
- Einstellungen zeigen Version und Commit; eigenes Protokoll in der Seitenleiste; Sprachwahl in den
  Einstellungen; Commit in Einstellungen und Protokoll anzeigen.
- CI: Dependabot fuer GitHub Actions.

### Behoben

- Diagnose und Sicherheit: SMART-Status, letztes XProtect-Update und Akkuwerte fehlten, weil die App die
  Ausgaben von macOS nicht verstand. Systeminfos fragt sie nun nur noch einmal statt mehrfach ab.
- Start-Objekte: Signatur, laufende Dienste und Exit-Codes werden richtig gelesen. Bisher galten alle
  Programme als „Nicht signiert“ und „läuft nicht“.
- Ruhezustand: Die App rief `pmset` unter einem falschen Pfad auf und meldete deshalb immer „Nichts
  hält den Mac wach“. Jetzt nennt sie die Programme und zeigt auch Aufwachzeiten.
- Automatische Updates und Bildschirmsperre werden bei macOS direkt abgefragt. Bisher warnte die App
  auch bei richtiger Einstellung. Gibt macOS keine klare Auskunft, steht das da, statt einer Warnung.
- Wartung: „LaunchServices neu aufbauen“ meldete Erfolg, obwohl Apple den Befehl entfernt hat. Die Aktion
  heißt jetzt „Programme neu anmelden“, hilft bei fehlenden Einträgen unter „Öffnen mit“ und meldet Fehler.
- Lokaler Bau: `scripts/build-app.sh` nutzt ein installiertes Xcode, wenn nur die Command Line Tools
  aktiv sind. Mit dem macOS-27-SDK brach der Bau sonst ab („SwiftUIMacros not found“).
- Backup: „kein Backup gefunden“ stand auch da, wenn nur das Laufwerk fehlte oder der Zugriff. Die App
  unterscheidet das jetzt. Fehlt das Laufwerk, fragt die Diagnose vorher nach; die Übersicht zeigt das Ergebnis.
- Festplattenvollzugriff: Die Prüfung hing am Ordner von Apple Mail und lag ohne ihn falsch. Verweigert macOS
  ein externes Laufwerk, sagt die App das schon bei der Auswahl und nennt den Weg zur Freigabe.
- Komplett-Scan: Externe Laufwerke blieben „nicht lesbar“, weil Admin-Befehle den Festplattenvollzugriff der
  App nicht erben. Die App misst sie jetzt selbst und nennt sonst den Grund.
- Eine Firewall, die alle eingehenden Verbindungen blockiert, gilt als eingeschaltet.
- Vorschläge zum Aufräumen: Unbedenkliches steht vor dem, was du vorher ansehen solltest. Dateien zählen nur
  noch einmal, neuere iPhone-Backups gar nicht mehr. Reicht es nicht für das Ziel, steht da, wie viel fehlt.

### Hinzugefügt

- Sparziel je Laufwerk: Die Vorschläge zum Aufräumen gibt es auch für externe Laufwerke, mit eigenem GB-Ziel.
  Time-Machine-Laufwerke bleiben außen vor, gelöscht wird nichts von selbst.
- Backups: Diagnose und Übersicht zeigen Time Machine und die Finder-Backups von iPhone und iPad getrennt,
  je Gerät mit Datum. Unter „Abfälle“ stehen Gerätename und Datum statt der Kennung.
- Einstellungen und Protokoll nennen neben der Version den Commit, aus dem die App gebaut wurde.
- Das Protokoll hat einen eigenen Eintrag in der Seitenleiste und ein Hilfethema.

### Geändert

- CI (W18): Dependabot schlägt neue Versionen der GitHub Actions monatlich in einem gemeinsamen PR vor. Bestehende SHA-Pins bleiben erhalten; Kai prüft und merged.
- Ein fertiges Release bricht ab, wenn sein Abschnitt in diesem Changelog fehlt.
- Die Sprache lässt sich in der App umstellen: fox_mymac → Einstellungen (wie macOS, Deutsch, Englisch).
- Speicher: Drei klar getrennte Abschnitte mit einheitlicher Schrift, Anteilsbalken und Erklärungen zu den
  Systemordnern. Der Komplett-Scan zeigt jedes Laufwerk für sich, Unterordner lassen sich aufklappen.
- Der Komplett-Scan fragt nur noch einmal nach dem Admin-Passwort, auch mit externen Laufwerken. Lässt sich
  ein Laufwerk nicht lesen, sagt die App das.

## [1.1.0] – 2026-12-28

### Hinzugefügt

- Englische Oberfläche. Die App folgt der Systemsprache; andere Sprachen sehen Englisch. Pro App
  umstellbar unter Systemeinstellungen → Allgemein → Sprache & Region → Programme.
- Hilfe in Deutsch und Englisch: erklärt jeden Bereich und was die Ergebnisse bedeuten. Erreichbar
  über das Fragezeichen in der Symbolleiste und das Hilfe-Menü (⌘?). Sie liegt in der App, es wird
  nichts aus dem Netz geladen.
- Die CI prüft, dass jeder sichtbare Text übersetzt ist.
- Protokoll im Hilfe-Menü: zeigt, welche Prüfungen liefen und was schiefging. Es bleibt auf dem Mac
  (`~/Library/Logs/fox_mymac`, höchstens 1 MB, 14 Tage); Namen, Pfade und Kennungen werden vor dem
  Schreiben geschwärzt. Nach einem Fehler führt ein Knopf direkt dorthin.
- Der Release-Workflow baut auch Vorabversionen (`vX.Y.Z-beta.1`) und kennzeichnet sie als solche.

### Geändert

- Das eigene Menü „Bearbeiten“ heißt jetzt „Papierkorb“, weil die deutsche App das Standardmenü
  „Bearbeiten“ bereits hat.

### Behoben

- „Ganzen Mac scannen“ scheiterte auf jedem Mac: Ein einziger nicht lesbarer Ordner verwarf das ganze
  Ergebnis, und die Zeilenumbrüche der Ausgabe gingen verloren. Schlägt der Scan trotzdem fehl, nennt
  die App jetzt den Grund.
- Prüfungen mit mehr als 64 KB Ausgabe (z. B. Ruhezustand-Protokoll) konnten hängen bleiben.

## [1.0.0] – 2026-12-27

Erste veröffentlichte Version.

### Hinzugefügt

- App-Icon: Mac-Display mit Fuchsohren (`App/AppIcon.svg`, `App/AppIcon.icns`).
- `scripts/build-dmg.sh` baut ein DMG mit App und Verweis auf „Programme“; die CI legt es als
  Artefakt ab.
- Release-Workflow: Ein Tag `vX.Y.Z` baut das DMG und veröffentlicht es mit Prüfsumme und SBOM.

### Sicherheit

- `SECURITY.md` beschreibt, wie Schwachstellen vertraulich gemeldet werden.
- GitHub Actions in der CI sind auf Commit-SHAs gepinnt statt auf bewegliche Tags.
- Testdaten enthalten nur noch Platzhalter für Seriennummer und fremde Konten.
- Aufräumen (W7) bietet Dockers Datenordner nicht mehr an. Darin liegt die virtuelle Platte mit
  allen Images, Containern und Volumes; verschoben wäre Docker leer oder beschädigt.
- Aufräumen bietet `~/.cache` nicht mehr als Ganzes an, nur noch bekannte Werkzeug-Caches
  (`uv`, `pre-commit`); Modell-Caches bleiben ausgeschlossen.
- Xcode-Archive stehen in einer eigenen Kategorie mit Warnhinweis und lassen sich nur einzeln
  auswählen, weil sie Release-Builds und Symboldateien enthalten.
- Login-Items: Namen und App-Pfade werden osascript nur noch als Argumente übergeben und nicht mehr
  in den AppleScript-Text eingesetzt. Ein präparierter Name konnte vorher beliebige Shell-Befehle
  ausführen (W1).
- Login-Items: Hinzufügen nimmt nur absolute Pfade auf ein `.app`-Bundle an (W1).
- Caches und Log-Dateien werden in den Papierkorb gelegt statt endgültig gelöscht, und nur Pfade
  unterhalb der jeweiligen Ordner werden angefasst (W1).

### Geändert

- CI legt das App-Paket bei jedem Lauf als ZIP zum Herunterladen ab (Artefakt
  `fox_mymac-app-<commit>`, 14 Tage). Das Paket ist jetzt ad-hoc signiert, damit macOS eine
  heruntergeladene Kopie nicht als beschädigt meldet; Anleitung im README.

- Löschen von Caches und Log-Dateien fragt vorher nach (mit Größe) (W1).
- Ein Fehler beim Löschen bricht nicht mehr ab; alle ausgewählten Dateien werden versucht und
  Fehler in der Statuszeile gemeldet. Die Liste zeigt danach nur noch, was wirklich noch da ist (W1).
- Log-Dateien mit 0 Byte lassen sich jetzt auch auswählen und löschen (W1).
- Fachlogik liegt im neuen Ziel `FoxMymacCore` mit Tests (`swift test`) (W1).
- Speicher- und Log-Scans laufen nebenläufig; die Oberfläche blockiert während des Scans nicht mehr (W2).
- Login-Items: Accessibility-Check entfernt, stattdessen Hinweis auf Automation-Berechtigung (W2).
- Übersicht: Prozessor-Karte mit Kernaufteilung (Leistung/Effizienz), Modell-Karte statt
  Grafik-Karte, Seriennummer ohne OS-Angabe (W2).
- Sidebar-Einträge sind direkt klickbar (W2).
- `.gitignore` ergänzt (`.build/`, `.DS_Store`, `*.xcuserdata/`) (W2).

### Behoben

- Katalognummern wie „(A36)“ oder „(C21)“ stehen nicht mehr in der Oberfläche (D-NEU).
- Übersicht: Größen in den Befunden erscheinen als MB oder GB statt als Byte-Zahl, ebenso in den
  Texten für die lokale KI (D-NEU).
- Ruhezustand & Wartung: gruppierte Liste im Stil der Systemeinstellungen, jede Aktion mit kurzer
  Erklärung und gleich breitem Knopf. Aktionen mit Admin-Passwort stehen unten mit Schloss, die
  Rückfrage nennt die Aktion. Der doppelte Hinweis zum Ruhezustand ist weg (D-NEU).
- Speicher-Analyse (A36): Jeder Vorschlag zeigt seine Fundstellen mit Größe zum Aufklappen, vorher
  gab es nur Summen. Das Ziel in GB lässt sich auch beim Start aus Xcode eintippen und wirkt nach
  der Analyse sofort. Der Hinweis auf Time-Machine-Schnappschüsse erscheint nur noch, wenn es
  welche gibt (D-NEU).
- Speicher: Nach dem Klick auf „Speicher“ blieb das Fenster leer, auch die Seitenleiste
  verschwand. Die Ansicht verlangte mehr Höhe als das Fenster; jetzt scrollt sie. Die Knöpfe der
  Vorschläge („Aufräumen öffnen“ usw.) wechseln aus diesem Bereich jetzt wirklich die Ansicht.
  Neues Testziel `FoxMymacViewTests` vermisst die Ansicht (D-NEU).
- Komplett-Scan (A37): Andere Benutzerkonten wurden nicht zusammengefasst, weil die Pfade mit
  `/System/Volumes/Data/Users/` beginnen; ihre Unterordner waren sichtbar. Jetzt je Konto genau
  eine Summe ohne Doppelzählung. Die Gesamtgröße kam aus der ersten du-Zeile statt aus dem
  Eintrag der Wurzel. „Abbrechen“ beendet jetzt den laufenden Vorgang. `DuTreeNode` ist ein
  Werttyp (Swift-6-Fehler zu `Sendable`), zwei Compiler-Warnungen behoben (D-NEU).
- Speicher-Analyse (A36): Dateien in VM-Paketen und Mediatheken (z. B. `VM.vmwarevm/disk.vmdk`,
  `Photos Library.photoslibrary`) wurden nicht ausgeschlossen, weil nur die letzte Pfadkomponente
  geprüft wurde. Komplett-Scan: die Laufwerksprüfung erkennt Symlinks jetzt zuverlässig; drei seit
  W13/W14 rote Tests sind wieder grün (D-NEU).
- Sicherheit: Der Abschnitt „Start-Objekte“ lag über den Schutzfunktionen und verdeckte die
  Systemerweiterungen. Ursache war der Inspector mitten in der scrollenden Seite; er hängt jetzt an
  der obersten Ebene. Die Tabellen zeigen bis zu 12 Zeilen statt drei und füllen in den Bereichen
  „Erweiterungen“ und „Start-Objekte“ die ganze Fläche. Lange Namen werden in der Mitte gekürzt,
  der volle Name steht im Tooltip (D-NEU).
- CI lief nie: `macos-14` wurde sofort abgebrochen. Jetzt `macos-15` mit `swift build` und
  `swift test` (W1).
- `import Observation` in den Services ergänzt (W1).
- Seriennummer blieb leer: Fallback-Kette system_profiler JSON → ioreg → Klartext (W2).
- Freier Speicher stimmte nicht mit Finder überein: jetzt
  `volumeAvailableCapacityForImportantUsage` inkl. purgeable Space (W2).
- Grafikname blieb auf neueren macOS leer: Klartext-Fallback „Chipset Model:“ (W2).
- Dashboard-Button „Nach Updates suchen“ prüft verfügbare macOS-Updates (`softwareupdate -l`,
  manuell ausgelöst) (W2).
- CI lief ab 2026-12-17 nicht mehr: `macos-15` bekam keine Runner, Jobs wurden nach 15 Minuten ohne
  einen Schritt abgebrochen (PR #13, #14). Jetzt `macos-latest` (derzeit `macos-26-arm64`).
- CI: Push-Läufe nur noch auf `main`, `vibe/**`-Branches laufen über den Pull Request; ein neuer
  Push bricht den veralteten Lauf ab; Job-Timeout 20 Minuten.
