# fox_mymac

<img src="App/AppIcon.svg" alt="Logo von fox_mymac: Mac-Display mit Fuchsohren und Fuchsgesicht" width="128">

macOS-Tool (SwiftUI), das Systemzustände anzeigt und behebbare Alltagsprobleme löst.

## MVP-Use-Cases

- **A1 Speicher:** größte Ordner im Home-Verzeichnis + App-Caches unter `~/Library/Caches`; Caches lassen sich nach Rückfrage in den Papierkorb legen
- **A3 Log-Dateien:** alte Logs (`~/Library/Logs`, DiagnosticReports, CrashReporter) finden und nach Rückfrage in den Papierkorb legen
- **B5 Login-Items:** Startprogramme (Login Items) anzeigen, hinzufügen und entfernen (über System Events, braucht Accessibility-Berechtigung)
- **D13 Systeminfo:** CPU, RAM, GPU, Modell, Seriennummer, macOS-Version, Volume-Füllstand

## Start

```bash
swift run
```

Tests der Fachlogik:

```bash
swift test
```

oder in Xcode öffnen (`Package.swift` als Projekt).

## App-Paket

```bash
bash scripts/build-app.sh
# -> build/fox_mymac.app
bash scripts/build-dmg.sh
# -> build/fox_mymac.dmg
```

Das App-Paket hat eine eigene Bundle-ID (`dev.fox.foxmymac`) und `Info.plist` –
darüber vergibt macOS die Automation-Berechtigung pro App (Login-Items):
Datenschutz & Sicherheit → Automation → fox_mymac → System Events.

**Immer das App-Paket starten** (`open build/fox_mymac.app`), nicht `swift run`:
Ohne Bundle-ID meldet macOS im Konsolen-Log NSCocoaErrorDomain Code=4097
(linkd/AppIntents) und „missing main bundle identifier“.

## Zum Ausprobieren herunterladen

fox_mymac ist **kostenlos und Open Source** (MIT-Lizenz, siehe `LICENSE`). Der komplette
**Quellcode ist öffentlich einsehbar** auf
[GitHub](https://github.com/KaiDeWitzka/fox_mymac) – jede Zeile, die auf deinem Mac läuft,
kannst du dort nachlesen und mit `swift build` selbst bauen.

Die CI baut bei jedem PR und jedem Merge auf `main` das App-Paket und legt es als DMG und ZIP ab
(14 Tage aufbewahrt):

1. Unter **Actions** den letzten grünen Lauf „CI“ öffnen (für `main` oder den gewünschten PR).
2. Unten bei **Artifacts** `fox_mymac-dmg-<commit>` herunterladen (GitHub-Anmeldung nötig),
   entpacken und `fox_mymac.dmg` öffnen.
3. `fox_mymac.app` im Fenster auf „Applications“ ziehen und die App einmal öffnen. macOS blockiert den Start,
   weil die App nicht von Apple notarisiert ist.
4. **Systemeinstellungen → Datenschutz & Sicherheit → „Dennoch öffnen“** klicken und bestätigen
   – oder alternativ im Finder **Rechtsklick auf die App → „Öffnen“** und bestätigen.
   Danach startet die App normal.

### Warum die Warnung? (und was ein Developer-Account ändern würde)

Die Download-Version ist **ad-hoc signiert, nicht notarisiert** – dafür braucht es keinen
Apple-Developer-Account, deshalb ist die App kostenlos verteilbar. Die Gatekeeper-Warnung ist
bei dieser Variante normal. Wer die Warnung ganz vermeiden will, braucht eine Mitgliedschaft
im Apple Developer Program (99 $/Jahr) für eine Developer-ID-Signatur + Notarisierung –
dann zeigt macOS „Von Apple überprüft“ an.

### Selbst bauen

```bash
git clone https://github.com/KaiDeWitzka/fox_mymac.git
cd fox_mymac
swift build
swift test   # Tests für die Fachlogik (FoxMymacCore)
```

Einschränkungen: nur für Apple Silicon (arm64), macOS 14 oder neuer; ad-hoc signiert, nicht
notarisiert. Berechtigungen (Automation, Festplattenvollzugriff) fragt macOS für diese Kopie neu ab –
bei der ad-hoc-signierten Download-Version gilt eine erteilte Berechtigung nur für genau diesen Build.

## Struktur

- `Sources/fox_mymac/fox_mymacApp.swift` — App-Einstieg
- `Sources/fox_mymac/Models/` — Datenmodelle
- `Sources/FoxMymacCore/` — Fachlogik ohne SwiftUI, per `swift test` geprüft (osascript-Aufrufe, sicheres Löschen, Parser für system_profiler/ioreg/softwareupdate)
- `Sources/fox_mymac/Services/` — Services der App (DiskScanner, LogCleaner, LoginItemsService, SystemInfoService)
- `Tests/FoxMymacCoreTests/` — Tests für `FoxMymacCore`
- `Sources/fox_mymac/Views/` — SwiftUI-Views inkl. ContentView-Navigation
- `docs/produktionsreife/` — Kampagnen-Protokoll (UEBERGABE, KONTEXT, STAND, review)

## Hinweise

- Login-Items brauchen die Accessibility-Berechtigung des Tools.
- Gelöscht wird nie endgültig: Caches und Logs landen im Papierkorb, und nur Pfade unterhalb der jeweiligen Ordner werden angefasst.
- Werte wie Namen von Login-Items oder App-Pfade werden osascript nur als Argumente übergeben, nie in den Skripttext eingesetzt.
- Der Garantie-Check bei Apple wird nicht aus der App aufgerufen, sondern als Link im Browser geöffnet.
