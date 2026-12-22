# fox_mymac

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
```

Das App-Paket hat eine eigene Bundle-ID (`dev.fox.foxmymac`) und `Info.plist` –
darüber vergibt macOS die Automation-Berechtigung pro App (Login-Items):
Datenschutz & Sicherheit → Automation → fox_mymac → System Events.

**Immer das App-Paket starten** (`open build/fox_mymac.app`), nicht `swift run`:
Ohne Bundle-ID meldet macOS im Konsolen-Log NSCocoaErrorDomain Code=4097
(linkd/AppIntents) und „missing main bundle identifier“.

## Zum Ausprobieren herunterladen

Die CI baut bei jedem PR und jedem Merge auf `main` das App-Paket und legt es als ZIP ab
(14 Tage aufbewahrt):

1. Unter **Actions** den letzten grünen Lauf „CI“ öffnen (für `main` oder den gewünschten PR).
2. Unten bei **Artifacts** `fox_mymac-app-<commit>` herunterladen (GitHub-Anmeldung nötig) und
   entpacken; darin liegt `fox_mymac.zip`, ebenfalls entpacken.
3. `fox_mymac.app` z. B. nach „Programme“ ziehen und einmal öffnen. macOS blockiert den Start,
   weil die App nicht von Apple notarisiert ist.
4. **Systemeinstellungen → Datenschutz & Sicherheit → „Dennoch öffnen“** klicken und bestätigen.
   Danach startet die App normal.

Einschränkungen: nur für Apple Silicon (arm64), macOS 14 oder neuer; ad-hoc signiert, nicht
notarisiert. Berechtigungen (Automation, Festplattenvollzugriff) fragt macOS für diese Kopie neu ab.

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
