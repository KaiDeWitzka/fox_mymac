# Auftrag: Speicher-Analyse, Komplett-Scan und lokale KI

Stand 2026-12-25, Auftraggeber Kai, verfasst von Claude für Vibe. Gilt zusätzlich zu
`docs/design/ui-v2.md` und `docs/use-cases.md`. Neue Katalog-IDs: **A36**, **A37**, **G38**.
D- und W-Nummern erst direkt vor dem Push vergeben (`D-NEU`).

**Keine Welle ohne Go von Kai.** Vorgeschlagene Reihenfolge: Welle 1 = A36, Welle 2 = A37,
Welle 3 = G38. Jede Welle ist ohne die folgenden nutzbar.

## 0. Grundsätze für alle drei Teile

- **Messen ist nicht Löschen.** Analyse, Scan und KI lesen nur. Gelöscht wird ausschließlich über
  die bestehenden Bereiche, nur über `SafeDeleter` in den Papierkorb, nur in erlaubten Ordnern des
  angemeldeten Benutzers und mit „Rückgängig“ (W8).
- **Nie mit Admin-Rechten löschen oder verschieben.** Admin-Rechte gibt es nur für den
  Messbefehl in A37.
- **Keine Netzanfragen**, auch nicht für die KI (siehe G38).
- **Fest geregelte Ausschlüsse bleiben fest.** Was nie angeboten wird (z. B. Dockers Datenordner,
  `~/.cache` als Ganzes, Modell-Caches, Xcode-Archive nur einzeln), entscheiden Regeln in
  `FoxMymacCore`, nicht die KI.
- Logik (Regeln, Parser, Rangfolge, Befehle) als reine Funktionen in `FoxMymacCore` mit Tests;
  Views und Services bleiben dünn.
- Lade-, Leer-, Fehler- und „noch nicht geprüft“-Zustände wie in `ui-v2.md`; Bedienung per
  Tastatur und VoiceOver (BITV 2.0 / WCAG 2.1 AA).

## 1. A36 Speicher-Analyse mit Vorschlägen

**Ziel:** Die Frage „Du möchtest Speicherplatz freiräumen?“ mit einer kurzen, sortierten Liste
beantworten: was es bringt und wo man es erledigt.

### Ablauf

1. Einstieg: Knopf „Speicher analysieren“ in der Übersicht und im Bereich Speicher.
2. Optional ein Ziel: „Wie viel möchtest du frei machen?“ (Feld in GB, leer = kein Ziel).
3. Die Analyse läuft im Benutzerordner (ohne Admin) und nutzt vorhandene Ergebnisse
   (DiskScanner, Aufräumen-Katalog, Downloads, Logs).
4. Ergebnis: Liste von Vorschlägen. Jeder Vorschlag hat Titel, geschätzte Ersparnis, kurze
   Begründung und **genau eine Aktion** („Im Bereich Aufräumen öffnen“, „Downloads öffnen“ …).
   Die Aktion springt in den Bereich und wählt dort vor; die Bestätigung bleibt beim Nutzer.
5. Mit Ziel: Summe der Vorschläge bis zum Ziel hervorheben („Mit diesen 3 Schritten etwa 21 GB“).
   Ohne Ziel: nach Ersparnis absteigend.

### Regeln (erste Fassung, erweiterbar)

| Regel | Quelle | Schwelle | Aktion |
| --- | --- | --- | --- |
| Xcode-Abfälle | Katalog `a14-xcode` | > 1 GB | Aufräumen |
| Xcode-Archive | Katalog `a14-archives` | > 1 GB | Aufräumen (Warnhinweis bleibt) |
| Paketmanager-Caches | Katalog `a15-caches` | > 500 MB | Aufräumen |
| iPhone-/iPad-Backups | Katalog `a16-backups` | Backup älter als 180 Tage | Aufräumen |
| Alte Downloads | Downloads (W4) | älter als 90 Tage, Summe > 500 MB | Downloads |
| Installer schon installierter Apps | Downloads | `.dmg`/`.pkg`, App liegt in `/Applications` | Downloads |
| Große, lange nicht geöffnete Dateien | Benutzerordner | > 1 GB, letzter Zugriff > 365 Tage | Im Finder zeigen |
| Papierkorb | `~/.Trash` | > 1 GB | Hinweis „Papierkorb leeren“ (Finder) |
| Alte Log-Dateien | Logs | > 200 MB | Log-Dateien |
| Lokale Time-Machine-Schnappschüsse (A17) | `tmutil listlocalsnapshots /` | ≥ 1 | Nur Hinweis, kein Löschen in dieser Welle |

Hinweise:
- „Letzter Zugriff“ über `URLResourceValues.contentAccessDate`; fehlt der Wert, Datei nicht
  vorschlagen.
- Ausgeschlossen von „Große Dateien“: `~/Library`, Fotos-Mediathek, Musik-/TV-Mediathek,
  Virtualisierungs- und Container-Images (`*.vmwarevm`, `*.utm`, `*.pvm`, Docker), iCloud-Dateien,
  die nur in der Cloud liegen (nichts herunterladen).
- Der Papierkorb wird nie von fox_mymac geleert (wäre endgültig).

### Modell (FoxMymacCore)

```swift
public struct SpaceSuggestion: Identifiable, Equatable, Sendable {
    public let id: String            // z. B. "a36-xcode"
    public let title: String
    public let reason: String
    public let estimatedBytes: Int64
    public let targetSection: String // Sidebar-ID, z. B. "cleanup"
    public let actionTitle: String
}

public enum SpaceAnalysis {
    /// Wendet die Regeln auf gemessene Werte an (keine Dateisystemzugriffe).
    public static func suggestions(from input: SpaceAnalysisInput) -> [SpaceSuggestion]
    /// Sortiert; mit Ziel: kleinste Zahl an Schritten, die das Ziel erreicht, zuerst.
    public static func plan(_ s: [SpaceSuggestion], targetBytes: Int64?) -> (selected: [SpaceSuggestion], rest: [SpaceSuggestion])
}
```

Die Vorschläge erscheinen zusätzlich als Befunde der Gruppe „Kann weg“ in der Übersicht (W10).

### Abnahme A36

- Tests: jede Regel mit Grenzwerten (knapp darunter / darüber), Ausschlüsse (Docker, `~/.cache`,
  Modell-Caches, Cloud-Dateien), `plan` mit und ohne Ziel, Ziel nicht erreichbar.
- Keine Aktion löscht direkt aus der Analyse heraus.
- Screenshots hell + dunkel, VoiceOver liest Titel, Ersparnis und Aktion.

## 2. A37 Komplett-Scan des Macs (mit Admin-Bestätigung)

**Ziel:** Auf ausdrücklichen Wunsch messen, was auf dem ganzen Datenvolume Platz belegt, auch
außerhalb des eigenen Benutzerordners.

### Ablauf

1. Knopf „Ganzen Mac scannen …“ im Bereich Speicher, mit Erklärtext: was gemessen wird, dass ein
   Admin-Passwort nötig ist, dass nichts gelöscht wird.
2. **Vorprüfung Festplattenvollzugriff** (vorhandene C9-Prüfung). Fehlt er: Hinweis mit Link zu
   Datenschutz & Sicherheit → Festplattenvollzugriff und Wahl „Trotzdem scannen (unvollständig)“
   oder „Abbrechen“. Grund: Auch Root-Prozesse werden von macOS für geschützte Ordner (Mail,
   Nachrichten, Safari …) blockiert, solange die App keinen Festplattenvollzugriff hat.
3. Rückfrage-Dialog (irreversibel ist hier nichts, aber Admin-Rechte → immer bestätigen).
4. Ausführung über den vorhandenen Admin-Weg (`osascript … with administrator privileges`,
   siehe `AdminCommands`). macOS zeigt den Passwortdialog.
5. Fortschritt mit „Abbrechen“; Ergebnis als Baum (Ebene 1–3) mit Größen.

### Befehl

- Fest im Code als Konstante in `AdminCommands`, **keine Benutzereingaben, keine Pfade aus der UI**:
  `du -x -k -d 3 /System/Volumes/Data 2>/dev/null` (Ausgabe in eine temporäre Datei im
  Benutzer-Temp-Verzeichnis mit Rechten 0600, danach als Benutzer lesen und löschen).
- `-x`: nur dieses Volume; das versiegelte Systemvolume und eingehängte Laufwerke bleiben außen vor.
- Abbrechen beendet den Prozess; Teilergebnisse werden verworfen.

### Option: externe Laufwerke (Entscheidung Kai, ab Werk aus)

- Im Dialog vor dem Scan eine Checkbox „Auch externe Laufwerke scannen“, standardmäßig **aus**.
  Erst wenn sie aktiv ist, listet die App die eingehängten Laufwerke zur Auswahl.
- Die Auswahl kommt **nur** aus `FileManager.mountedVolumeURLs(includingResourceValuesForKeys:options:)`
  (lokale Laufwerke unter `/Volumes`, keine Netzlaufwerke, nicht das Startvolume). Freie
  Pfadeingabe gibt es nicht.
- Unmittelbar vor dem Start prüft eine Funktion in FoxMymacCore, dass jeder gewählte Pfad noch ein
  eingehängtes Volume aus dieser Liste ist (`FullScanParsing.isAllowedVolume`), sonst Abbruch.
- Der Pfad wird osascript als Argument übergeben und im Skript nur über `quoted form of item 1 of
  argv` verwendet, **nie in den Skripttext eingesetzt** (gleiches Muster wie die Login-Items seit W1).
  Je Laufwerk ein eigener Lauf mit `du -x`.
- Ergebnisse je Laufwerk getrennt anzeigen; auch hier keine Lösch-Aktion.
- Zusätzliche Tests: `isAllowedVolume` (Startvolume, Netzlaufwerk, nicht mehr eingehängt,
  Pfad mit `..`, Symlink), Aufbau des osascript-Aufrufs (Pfad nur in `argv`).
- Parser `FullScanParsing.parseDu(_:)` in FoxMymacCore (Zeilen „KB<TAB>Pfad“, Pfade mit Leerzeichen
  und Umlauten, kaputte Zeilen überspringen).

### Datenschutz

- **Andere Benutzerkonten** (`/Users/<anderer>`): nur eine Summe je Konto, keine Unterordner- oder
  Dateinamen. Kontoname anzeigen ist in Ordnung.
- Ergebnis nur im Speicher halten, nicht auf die Platte schreiben (außer der kurzlebigen
  Temp-Datei oben), nicht protokollieren.
- Aus Ordnern außerhalb des eigenen Benutzerordners gibt es **keine Lösch-Aktion**, nur
  „Im Finder zeigen“ und ggf. einen erklärenden Hinweis.

### Abnahme A37

- Tests: Parser (normale Zeilen, Leerzeichen, Umlaute, leere/kaputte Zeilen), Aggregation anderer
  Benutzerkonten auf eine Summe, der Befehl ist eine Konstante ohne Interpolation.
- Manuelle Prüfung durch Kai: mit und ohne Festplattenvollzugriff, Abbrechen im Passwortdialog,
  Abbrechen während des Scans.
- Hinweis in README: Bei der ad-hoc-signierten Download-Version bindet macOS den
  Festplattenvollzugriff an genau diesen Build; nach jedem neuen Build neu erteilen.

## 3. G38 Lokale KI (Apple Foundation Models)

**Ziel:** Befunde und Vorschläge in einfachen Worten erklären und Fragen zum Scan beantworten.
Die KI **erklärt und fasst zusammen, sie entscheidet nichts**.

### Technik

- Framework `FoundationModels` (ab macOS 26), ausschließlich das Modell auf dem Gerät
  (`SystemLanguageModel.default`). **Kein Private Cloud Compute**, keine anderen Anbieter.
- Code hinter `#if canImport(FoundationModels)` und `if #available(macOS 26, *)`; Ziel bleibt
  macOS 14. Ohne macOS 26, ohne Apple Silicon oder mit ausgeschalteter Apple Intelligence
  erscheinen die KI-Funktionen nicht (Verfügbarkeit über `SystemLanguageModel.default.availability`
  prüfen und den Grund in den Einstellungen anzeigen).
- Apple Intelligence ist auf dem Mac in der EU und auf Deutsch verfügbar (seit macOS 15.4);
  Ausgabesprache = Systemsprache.

### Funktionen

1. **„Erklären“** an einem Befund, Start-Objekt, einer Systemerweiterung oder einem Vorschlag:
   Was ist das, wozu dient es typischerweise, worauf achten. Antwort mit dem Hinweis
   „Automatisch erzeugt, kann falsch sein“.
2. **Zusammenfassung** über der Vorschlagsliste aus A36 (2–3 Sätze).
3. **Fragen zum Scan** (Eingabefeld im Bereich Speicher): Die KI bekommt über Tool-Calling nur
   lesenden Zugriff auf die Scan-Ergebnisse (größte Ordner, Vorschläge, Summen).

### Grenzen (hart)

- Die KI sieht **keine Dateiinhalte**, nur Namen, Pfade, Größen, Datumsangaben und vorhandene
  Metadaten (Label, Bundle-ID, Signatur).
- Pfade anderer Benutzerkonten aus A37 bekommt die KI nicht.
- Keine Tools, die etwas auswählen, verschieben, löschen, Einstellungen ändern oder Admin-Befehle
  ausführen. Die Antworten der KI lösen nie selbst eine Aktion aus.
- Prompt-Texte (Instructions) als Konstanten im Code; Eingaben aus dem Dateisystem werden als Daten
  übergeben, nicht als Anweisungen (Dateinamen können präpariert sein).
- Keine Speicherung der Gespräche über die laufende Sitzung hinaus.

### Abnahme G38

- Tests (ohne Modell): Aufbau des Kontexts (enthält keine Inhalte, keine fremden Benutzerpfade),
  Verfügbarkeits-Weiche, Tool-Definitionen sind nur lesend.
- Manuelle Prüfung durch Kai auf macOS 26 mit Apple Intelligence an und aus.
- CI baut auf `macos-latest` (macOS 26-SDK); der Build für macOS 14 als Ziel bleibt grün.

## 4. Entscheidungen von Kai (2026-12-25)

1. **Schwellen** der Regeltabelle in A36 (90 Tage, 1 GB, 365 Tage usw.) werden so übernommen.
2. **Externe Laufwerke** scannt A37 nur, wenn der Nutzer es ausdrücklich wählt (Option, ab Werk
   aus). Umsetzung siehe Abschnitt 2, „Option: externe Laufwerke“.
3. **Doppelte Dateien** kommen später als eigener Schritt (rechenintensiv), nicht in A36–G38.
