# fox_mymac

macOS-Tool (SwiftUI), das Systemzustände anzeigt und behebbare Alltagsprobleme löst –
"Onyx, aber mit besserer Optik".

## MVP-Use-Cases

- **A1 Speicher:** größte Ordner im Home-Verzeichnis + App-Caches unter `~/Library/Caches` inkl. Löschfunktion
- **A3 Log-Dateien:** alte Logs (`~/Library/Logs`, DiagnosticReports, CrashReporter) finden und löschen
- **B5 Login-Items:** Startprogramme (Login Items) anzeigen, hinzufügen und entfernen (über System Events, braucht Accessibility-Berechtigung)
- **D13 Systeminfo:** CPU, RAM, GPU, Modell, Seriennummer, macOS-Version, Volume-Füllstand

## Start

```bash
swift run
```

oder in Xcode öffnen (`Package.swift` als Projekt).

## Struktur

- `Sources/fox_mymac/fox_mymacApp.swift` — App-Einstieg
- `Sources/fox_mymac/Models/` — Datenmodelle
- `Sources/fox_mymac/Services/` — Fachlogik (DiskScanner, LogCleaner, LoginItemsService, SystemInfoService)
- `Sources/fox_mymac/Views/` — SwiftUI-Views inkl. ContentView-Navigation
- `docs/produktionsreife/` — Kampagnen-Protokoll (UEBERGABE, KONTEXT, STAND, review)

## Hinweise

- Login-Items brauchen die Accessibility-Berechtigung des Tools.
- Der Garantie-Check bei Apple wird nicht aus der App aufgerufen, sondern als Link im Browser geöffnet.
