# Auftrag: UI Version 2

Stand 2026-12-18. Von Kai abgenommener Designvorschlag „Version 2 · nativ, hell und dunkel“.
Wellennummer wird erst beim Start vergeben (`W-NEU`). Start nur nach Go von Kai.

- **Entwurf:** Claude-Design-Canvas „fox_mymac – Designvorschlag“, Artboards *V2 · Übersicht* und
  *V2 · Sicherheit*, je hell und dunkel (<https://claude.ai/artifact/VAeS8C6cVh2K7K5pPDpDta>, privat,
  nur für Kai sichtbar). Alle Zahlen im Entwurf sind Beispielwerte.
- **Grundlage:** Design-Guides aus `KONTEXT.md` (pbakaus/impeccable, emilkowalski/skills
  `apple-design`), BITV 2.0 / WCAG 2.1 AA, Use-Case-Katalog `docs/use-cases.md`.

## Vorschlag: zwei Wellen

0. **Vorab: Rückgängig und Funde aus W7** (Abschnitte 6 und 7), klein und eigenständig, weil sie
   Verhalten beim Löschen ändern.
1. **UI-a: Grundlagen, Seitenleiste, Sicherheit** (Abschnitte 1, 2, 4, 5 unten).
2. **UI-b: Übersicht mit Befunden** (Abschnitt 3), baut auf UI-a auf.

## 1. Grundlagen

- **Nur native SwiftUI-Bausteine**, keine nachgebauten Web-Controls: `List` mit `.listStyle(.sidebar)`,
  `Table`, `Picker` mit `.pickerStyle(.segmented)`, `Button` mit `.bordered` / `.borderedProminent`,
  `LabeledContent`, `GroupBox`, `.inspector` (macOS 14), `DisclosureGroup`.
- **Systemschrift** (SF Pro, Standard in SwiftUI). Monospace (`.monospaced()`) nur für Bundle-IDs,
  Team-IDs, Pfade und Argumente.
- **Hell und dunkel** folgen dem System. Systemfarben (`.primary`, `.secondary`, Hintergründe,
  Trennlinien) statt fester Hex-Werte.
- **Akzentfarbe Fox-Orange** als Asset mit zwei Varianten. Nur für Auswahl, Symbole der Seitenleiste
  und die Hauptaktion, nicht als Deko:

  | Verwendung | hell | dunkel |
  |---|---|---|
  | Text, Symbole, Links | `#B3400A` | `#FDBA74` |
  | Füllung (Auswahl, Hauptbutton), Text weiß | `#C2410C` | `#C2410C` |

  Status: OK `#166534` / `#6EE7B7`, Warnung `#92400E` / `#FCD34D`. Alle Paare im Entwurf
  geprüft, Kontrast mindestens 4,5:1.
- **Status nie nur über Farbe:** immer SF Symbol plus Text. Zuordnung:

  | Bedeutung | SF Symbol |
  |---|---|
  | in Ordnung | `checkmark.circle` |
  | Warnung | `exclamationmark.triangle` |
  | wartet | `clock` |
  | nach Neustart | `arrow.clockwise` |
  | fehlt / verwaist | `exclamationmark.triangle` + Text „Verwaist“ |

- **Nicht verwenden** (aus impeccable): farbige Balken an einer Seite von Zeilen oder Kästen,
  Unicode-Zeichen oder Emoji als Icons, Raster gleich großer Kennzahl-Kacheln, Dekoration ohne
  Funktion.
- **Bewegung:** nur für Zustandswechsel, 150–250 ms, keine Lade-Choreografie; bei
  „Bewegung reduzieren“ nur Überblenden.

## 2. Seitenleiste

- `List(selection: $selection)` mit drei `Section`s: **Aufräumen** (Speicher, Downloads,
  Log-Dateien), **Start & Sicherheit** (Login-Items, Sicherheit), **System** (Ruhezustand &
  Wartung, Systeminfo). „Übersicht“ steht ganz oben ohne Überschrift.
- Bekannter Fehler beheben: `Section.id` ist `String`, die Auswahl ist `Section`. Mit
  `var id: Self { self }` und `.tag(section)` funktioniert die native Auswahl; die Button-Zeilen aus
  W2 entfallen. Regressionstest: Auswahl-Logik so kapseln, dass sie ohne UI testbar ist.
- Zähler mit `.badge(_:)`: Übersicht = Anzahl Befunde „Braucht dich“ + „Kann weg“, Sicherheit =
  Anzahl Warnungen.
- Fußzeile: Logo + „fox_mymac · nur lokal“.

## 3. Übersicht (UI-b)

- **Befunde** oben, nach Dringlichkeit gruppiert. Das ist das Wiedererkennungsmerkmal der App.
  - Modell in `FoxMymacCore`: `Finding { severity: .needsYou | .canGo | .ok, title, detail,
    action, source }`, erzeugt aus den Ergebnissen der vorhandenen Services. Sortierung und
    Gruppierung als reine Funktion mit Tests.
  - Gruppe **„Braucht dich“** (Warnungen, z. B. Erweiterung wartet, Firewall aus).
  - Gruppe **„Kann weg“** mit Gesamtgröße in der Überschrift (z. B. Xcode-Daten, alte Downloads).
  - Gruppe **„In Ordnung“** eingeklappt (`DisclosureGroup`), nennt die geprüften Punkte.
  - Je Befund genau **eine** Aktion, die in den passenden Bereich springt oder die
    Systemeinstellungen öffnet. Aufräumen läuft weiter über die vorhandenen Abläufe mit Papierkorb.
- **Zustand** darunter als `Table` oder `Grid`: Bereich, Zustand (Symbol + Text), Details, Link
  „Anzeigen“. Zeilen: Speicher (mit Kapazitätsbalken), Sicherheit, Backup, Akku, Ruhezustand.
  Bereiche, deren Daten noch fehlen (Backup D27, Akku D29), zeigen „noch nicht geprüft“.
- Kopfzeile: Titel, „zuletzt geprüft“, Export (Platzhalter für D28), Hauptbutton „Alles prüfen“.

## 4. Sicherheit (UI-a)

- Kopfzeile mit Segment-Picker **Alle | Schutz | Erweiterungen | Start-Objekte** und
  Aktualisieren-Button.
- **Schutzfunktionen:** zwei Gruppen nebeneinander im Stil der Systemeinstellungen
  (`LabeledContent`): FileVault, Firewall, Gatekeeper | SIP, Profile & MDM, XProtect. Eine Zeile mit
  Warnung ist hinterlegt und hat einen Button „Einstellungen“. Leerer Zustand erklärt sich selbst,
  z. B. „Keine installiert. Profile könnten Einstellungen erzwingen.“

### Systemerweiterungen (C23)

`SecurityParsing.systemExtensions` liefert heute rohe Zeilen inklusive Kategorie- und
Kopfzeilen. Neu: `struct SystemExtensionEntry` mit Parser für `systemextensionsctl list`.

| Feld | Quelle | Anzeige |
|---|---|---|
| Typ | Zeile `--- com.apple.system_extension.<typ>` | Treiber, Netzwerk, Endpoint Security |
| aktiviert / aktiv | die beiden `*`-Spalten | fließt in den Status |
| Team-ID | erste ID-Spalte | klein unter dem Hersteller |
| Bundle-ID | `(…)`-Teil vor der Version | klein unter dem Namen |
| Version | `(x.y.z/build)` | nur `x.y.z` |
| Name | Text vor `[…]` | fett |
| Status | `[activated enabled]` → **Aktiv**, `[activated waiting for user]` → **Wartet auf Freigabe**, `[terminated waiting to uninstall on reboot]` → **Weg nach Neustart** (ausgegraut) | Symbol + Text |

- Kategorie- und Spaltenkopfzeilen werden nicht als Einträge ausgegeben.
- Wartet eine Erweiterung auf Freigabe: Hinweisleiste über der Tabelle mit Button
  „Einstellungen öffnen“ (Anmeldeobjekte & Erweiterungen).
- Tests mit gespeicherter Beispielausgabe (Platzhalter-IDs), alle drei Status, mehrere Kategorien,
  leere Ausgabe.

### Start-Objekte (B6, weiter nur lesend)

`LaunchAgentEntry` wird erweitert. Alles mit Bordmitteln, nur lokal:

| Feld | Quelle |
|---|---|
| Programm, Argumente | `Program` / `ProgramArguments` aus der plist |
| Programm existiert? | Dateisystem; fehlt es → **Verwaist** (Warnung) |
| Signiert von | `codesign -dv --verbose=2` (Team-ID, Authority); nicht signiert → Warnung |
| Start | `RunAtLoad` → bei Anmeldung, `KeepAlive` → immer an, `StartInterval` / `StartCalendarInterval` → Zeitplan, `WatchPaths` → bei Dateiänderung, sonst „bei Bedarf“ |
| Läuft, PID, letzter Exit-Code | `launchctl print gui/<uid>/<label>` bzw. `system/<label>` |
| Deaktiviert | `launchctl print-disabled` |
| Angelegt / geändert | Datum der plist |
| Zugehörige App | Bundle-ID-Präfix gegen installierte Apps |

- Kein `spctl --assess` (kann bei Apple nachfragen).
- Ansicht: `Table` mit Name (+ Label klein), Art, Start, Zustand; Filter-Picker
  **Alle | Ohne Apple | Mit Hinweis (n)**; Auswahl öffnet einen `.inspector` mit allen Feldern, einer
  Hinweisbox bei Verwaist / Unsigniert und den Buttons „Im Finder zeigen“ sowie „Deaktivieren“
  (deaktiviert, kommt in einer späteren Welle).
- Ausgewählte Zeile: Standard-Auswahl von `Table`, Warnsymbol vor dem Namen, kein Seitenbalken.
- Tests: plist-Beispiele für jede Start-Art, fehlendes Programm, Ausgabe von `launchctl print`
  (Platzhalter).

## 5. Zustände (alle Ansichten)

- **Laden:** Platzhalterzeilen (`.redacted(reason: .placeholder)`), kein Spinner mitten im Inhalt.
- **Leer:** erklärender Satz statt „nichts gefunden“.
- **Fehler:** Problem und Ausweg nennen, z. B. „Kein Zugriff auf … Berechtigung unter … erteilen.“

## 6. Rückgängig statt Rückfrage

**Entscheidung (Kai, 2026-12-18, D-NEU):** Aktionen, die nur in den Papierkorb verschieben, laufen
ohne Rückfrage und lassen sich danach rückgängig machen. Löst die Rückfrage aus W1 ab.

Heute uneinheitlich: Log-Dateien und Speicher (Caches) fragen nach, Downloads (W4) und Aufräumen
(W7) verschieben ohne Rückfrage und ohne Rückgängig.

- **Gilt für:** Speicher (Caches), Downloads, Log-Dateien, Aufräumen (A14–A16) und alles Spätere,
  das über `SafeDeleter` in den Papierkorb geht.
- **Bleibt mit Rückfrage:** alles, was nicht umkehrbar ist oder stört: E32 (Finder/Dock neu
  starten), `xcrun simctl delete`, `brew cleanup`, `docker … prune`, spätere Admin-Aktionen,
  Deaktivieren von Start-Objekten.
- **Kern (`FoxMymacCore`):** `SafeDeleter.restore(_ outcome: DeletionOutcome) -> RestoreOutcome`
  verschiebt jedes `trashPath` zurück an `originalPath` (`FileManager.moveItem`). Nie
  überschreiben: liegt am Ursprungsort inzwischen wieder etwas, bleibt das Objekt im Papierkorb und
  wird gemeldet; ist es nicht mehr im Papierkorb (geleert), ebenfalls melden. Regressionstests für
  alle drei Fälle plus Teilerfolg.
- **Oberfläche:**
  - Nach dem Verschieben erscheint unten im Fenster ein Hinweis „3 Log-Dateien (1,2 GB) in den
    Papierkorb gelegt“ mit Button **Rückgängig** (siehe Entwurf V2 · Übersicht). Er bleibt etwa
    10 Sekunden bzw. bis zur nächsten Aktion, die ihn ersetzt. Bei Teilfehlern: „… 2 nicht
    verschoben“ mit Link zu den Details.
  - Zusätzlich über `UndoManager`: Bearbeiten › „Widerrufen: In den Papierkorb legen“ und ⌘Z,
    auch nachdem der Hinweis verschwunden ist.
  - VoiceOver kündigt das Ergebnis an (`AccessibilityNotification.Announcement`).
  - Die `confirmationDialog`s in `LogsView` und `StorageView` entfallen.
- Nach dem Wiederherstellen werden die Listen neu eingelesen, damit die Einträge wieder erscheinen.

## 7. Funde aus W7 (vorab beheben)

- **Docker:** `CleanupCatalog` A15 bietet `~/Library/Containers/com.docker.docker/Data` zum
  Verschieben an. Darin liegt die virtuelle Platte mit allen Images, Containern und Volumes;
  verschiebt man sie, ist Docker leer oder beschädigt, besonders wenn Docker läuft. Laut Katalog
  nur `docker system df` anzeigen und Aufräumen über `docker system prune` (mit Rückfrage). Bis
  dahin den Ordner aus A15 entfernen. Regressionstest: Katalog enthält keinen Docker-Datenordner.
- **`~/.cache` als Ganzes** ist sehr breit (Modelle, Werkzeug-Caches verschiedener Programme).
  Nur bekannte Unterordner anbieten (z. B. `~/.cache/pip`) oder jeden Eintrag mit Herkunft zeigen.
- **Xcode-Archives** enthalten Release-Builds. Laut Katalog nur einzeln und mit Warnhinweis,
  nicht zusammen mit DerivedData auswählbar.
- **Simulatoren:** `CoreSimulator/Caches` ist in Ordnung; Simulatoren selbst nur über
  `xcrun simctl delete unavailable`, nie per Ordner.

## Nicht in diesen Wellen

- Start-Objekte deaktivieren, Admin-Aktionen, C9, D25–D29 (eigene Wellen laut Katalog).
- Neugestaltung von Speicher, Downloads, Log-Dateien, Login-Items, Ruhezustand und Systeminfo über
  die neue Seitenleiste und die Grundlagen hinaus.

## Abnahme

- [ ] `swift build && swift test` grün in der CI; neue Parser und Logik mit Regressionstests.
- [ ] Hell und dunkel per Screenshot im PR, jeweils Übersicht bzw. Sicherheit.
- [ ] Kein Status nur über Farbe; VoiceOver liest Status, Tabellenzeilen und Buttons sinnvoll vor.
- [ ] Keine der unter „Nicht verwenden“ genannten Muster.
- [ ] Löschen: kein Bestätigungsdialog mehr bei Papierkorb-Aktionen, Rückgängig per Hinweis und ⌘Z
      funktioniert in allen vier Bereichen; Wiederherstellen überschreibt nie etwas.
- [ ] `CHANGELOG.md [Unreleased]`, `STAND.md`, `docs/use-cases.md` (Stand-Spalte) aktualisiert;
      in `STAND.md` die Entscheidung „Rückgängig statt Rückfrage“ eintragen und die W1-Zeile
      „Rückfrage vor dem Löschen“ als abgelöst markieren.
