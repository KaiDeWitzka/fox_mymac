# Use-Case-Katalog fox_mymac

Sammlung der umgesetzten und geplanten Use Cases. Die IDs laufen fortlaufend über alle Bereiche
(A1, A2, A3, B5, …). Vorhandene IDs bleiben unverändert; neue IDs werden ab 14 vergeben. Die Lücken
(4, 7, 8, 10–12) sind frei und werden nicht nachträglich belegt.

Ein Use Case kommt erst nach Go von Kai in eine Welle. Die Reihenfolge am Ende ist ein Vorschlag.

## Grundsätze für alle Use Cases

- **Erst zeigen, dann handeln.** Jeder Use Case beginnt nur lesend. Aktionen kommen später und
  immer mit Rückfrage.
- **Nichts endgültig löschen.** Dateien gehen über `SafeDeleter` in den Papierkorb, nur unterhalb
  fest erlaubter Ordner (W1). Wo ein Werkzeug sein eigenes Aufräumen mitbringt
  (`brew cleanup`, `xcrun simctl delete unavailable`), wird dieses benutzt statt im Dateisystem
  zu löschen.
- **Einstellungen rückgängig machbar.** Wer eine Einstellung ändert, speichert vorher den
  Ursprungswert und bietet „Zurücksetzen“ an.
- **Nur Bordmittel.** Befehle aus macOS selbst (`/usr/bin`, `/usr/sbin`, `/usr/libexec`,
  `/System/...`), fest verdrahtet mit absolutem Pfad. Werte von außen nur als Argument, nie im
  Befehls- oder Skripttext (W1).
- **Keine Anfragen an Dritte.** Einzige Ausnahme ist der Update-Check (`softwareupdate -l`), weil
  er nur auf Wunsch des Nutzers läuft (Entscheidung Kai, W2). Befehle, die heimlich ins Netz gehen
  können, werden nicht benutzt (z. B. `spctl --assess`).
- **Admin-Rechte nur wo nötig.** Zuerst alles ohne Admin. Wo Admin unvermeidbar ist: einzelner fest
  verdrahteter Befehl über `osascript … with administrator privileges` mit Passwortabfrage pro
  Aktion, ohne Nutzerwerte im Befehl. Kein privilegierter Hilfsdienst, solange es nicht anders geht.
- **Testbar.** Das Zerlegen von Befehlsausgaben liegt in `FoxMymacCore` und wird mit gespeicherten
  Beispielausgaben getestet (Platzhalterdaten, keine echten Seriennummern oder Namen).
- **Berechtigungen.** Wo macOS nachfragt (Ordner, voller Festplattenzugriff, Automation), braucht es
  das App-Paket mit Bundle-ID, damit die Abfrage bei fox_mymac landet.

## Übersicht

| ID | Use Case | Art | Admin | Prio | Stand |
|----|----------|-----|-------|------|-------|
| A1 | Speicher: größte Ordner, App-Caches | lesen + Papierkorb | nein | – | umgesetzt |
| A2 | Downloads aufräumen | lesen + Papierkorb | nein | hoch | umgesetzt (W4) |
| A3 | Alte Log-Dateien | lesen + Papierkorb | nein | – | umgesetzt |
| A14 | Abfälle von Xcode und Simulatoren | lesen + Aufräumen | nein | hoch | umgesetzt (W7) |
| A15 | Paketmanager- und Container-Caches | lesen + Aufräumen | nein | mittel | umgesetzt (W7) |
| A16 | iPhone- und iPad-Backups | lesen + Papierkorb | nein | mittel | umgesetzt (W7) |
| A17 | Lokale Time-Machine-Snapshots | lesen (löschen: Admin) | teils | niedrig | neu |
| A18 | Große Modelldateien (LM Studio u. Ä.) | lesen + Papierkorb | nein | niedrig | umgesetzt (W21) |
| A17 | Lokale Time-Machine-Snapshots | lesen (löschen: Admin) | teils | niedrig | umgesetzt (W20, nur lesend) |
| A18 | Große Modelldateien (LM Studio u. Ä.) | lesen + Papierkorb | nein | niedrig | neu |
| A36 | Speicher-Analyse mit Vorschlägen | lesen | nein | hoch | umgesetzt (W13) |
| A37 | Komplett-Scan des Macs (externe Laufwerke nur als Option) | lesen | ja | mittel | umgesetzt (W14) |
| B5 | Login-Items | lesen + ändern | nein | – | umgesetzt |
| B6 | Launch Agents und Daemons | lesen (später: Agents deaktivieren) | nein | hoch | umgesetzt (W5, nur lesend) |
| B19 | Ruhezustand-Blocker und Weckgründe | lesen | nein | hoch | umgesetzt (W6) |
| B20 | Ressourcenfresser | lesen | nein | niedrig | umgesetzt (W19) |
| C9 | Datenschutz-Berechtigungen | lesen | nein (aber voller Festplattenzugriff) | niedrig | umgesetzt (W12) |
| C21 | Sicherheits-Check | lesen | nein | hoch | umgesetzt (W5) |
| C22 | Konfigurationsprofile und MDM | lesen | nein | hoch | umgesetzt (W5) |
| C23 | Systemerweiterungen | lesen | nein | hoch | umgesetzt (W5) |
| C24 | XProtect-Stand | lesen | nein | mittel | umgesetzt (W5) |
| D13 | Systeminfo | lesen | nein | – | umgesetzt |
| D25 | Festplattengesundheit | lesen | nein | mittel | umgesetzt (W11) |
| D26 | Absturzübersicht | lesen | nein | mittel | umgesetzt (W11) |
| D27 | Backup-Stand (Time Machine) | lesen | nein | mittel | umgesetzt (W11) |
| D28 | Systembericht exportieren | lesen + Export | nein | niedrig | umgesetzt (W18) |
| D29 | Akku-Zustand | lesen | nein | mittel | umgesetzt (W11) |
| D30 | cron-Jobs & periodische Skripte (Persistence) | lesen | nein | mittel | umgesetzt (W17) |
| D31 | Quarantäne-Attribute auf Downloads | lesen | nein | niedrig | umgesetzt (W17) |
| D32 | unsignierte/auffällige Login-Items & LaunchAgents | lesen | nein | mittel | umgesetzt (W17) |
| D33 | Verdachts-Übersicht als Befunde | lesen | nein | niedrig | umgesetzt (W17) |
| E30 | Programme neu anmelden (LaunchServices) | Aktion | nein | mittel | umgesetzt (W6) |
| E31 | QuickLook-Cache zurücksetzen | Aktion | nein | mittel | umgesetzt (W6) |
| E32 | Finder, Dock, Menüleiste neu starten | Aktion | nein | mittel | umgesetzt (W6) |
| E33 | DNS-Cache leeren | Aktion | ja | niedrig | umgesetzt (W12) |
| E34 | Spotlight neu indizieren | Aktion | ja | niedrig | umgesetzt (W12) |
| F35 | Versteckte Einstellungen mit Zurücksetzen | Aktion | nein | niedrig | umgesetzt (W22) |
| G38 | Lokale KI erklärt Befunde (Apple Foundation Models) | lesen | nein | mittel | umgesetzt (W15) |

## A – Speicher und Aufräumen

### A2 Downloads aufräumen

- **Ziel:** Alte und große Dateien in `~/Downloads` finden.
- **Umgesetzt (W4):** Liste aller Dateien älter als X Tage (einstellbar), Auswahl, Papierkorb über
  `SafeDeleter` mit `~/Downloads` als erlaubtem Ordner.
- **Ansicht (geplant):** Liste mit Filter nach Alter (z. B. > 90 Tage), Größe (z. B. > 1 GB) und Typ.
  Hervorheben: `.dmg`/`.pkg`, deren App schon unter `/Applications` liegt; Duplikate wie
  `datei (1).pdf`.
- **Aktion:** Papierkorb über `SafeDeleter` mit `~/Downloads` als erlaubtem Ordner.
- **Hinweis:** macOS fragt beim ersten Zugriff auf Downloads nach (App-Paket nötig).

### A14 Abfälle von Xcode und Simulatoren

- **Ziel:** Oft viele GB, die gefahrlos weg können.
- **Bordmittel:** `~/Library/Developer/Xcode/DerivedData`, `…/Archives`, `…/iOS DeviceSupport`;
  `xcrun simctl list` und `xcrun simctl runtime list` für Simulatoren und Runtimes.
- **Aktion:** DerivedData und DeviceSupport in den Papierkorb; Simulatoren über
  `xcrun simctl delete unavailable`. Archives nur einzeln und mit Warnung (enthalten Builds für
  Releases).

### A15 Paketmanager- und Container-Caches

- **Ziel:** Größe der Caches zeigen und mit dem jeweiligen Werkzeug aufräumen.
- **Bordmittel bzw. vorhandene Werkzeuge:** Homebrew (`brew cleanup --dry-run`, dann
  `brew cleanup`, immer mit `HOMEBREW_NO_AUTO_UPDATE=1`), SwiftPM-, npm- und pip-Caches unter
  `~/Library/Caches`, Docker (`docker system df`, Aufräumen nur nach Rückfrage).
- **Hinweis:** Nur anzeigen, was installiert ist. Fehlt ein Werkzeug, Zeile ausblenden.

### A16 iPhone- und iPad-Backups

- **Ziel:** Alte Gerätebackups finden (oft zig GB).
- **Ort:** `~/Library/Application Support/MobileSync/Backup`. Gerätename und Datum aus der
  `Info.plist` des Backups.
- **Aktion:** Papierkorb, einzeln, mit Datum und Größe in der Rückfrage.
- **Hinweis:** Der Ordner ist geschützt; Zugriff braucht vollen Festplattenzugriff. Ohne diesen:
  Hinweis statt Liste.

### A17 Lokale Time-Machine-Snapshots

- **Ziel:** Erklären, warum der Speicher „voll“ wirkt, obwohl der Finder mehr Platz anzeigt.
- **Bordmittel:** `tmutil listlocalsnapshots /` (ohne Admin).
- **Aktion (später):** `tmutil deletelocalsnapshots <Datum>` braucht Admin.

### A18 Große Modelldateien

- **Ziel:** KI-Modelle (z. B. `~/.lmstudio/models`) mit Größe und letztem Zugriff zeigen.
- **Aktion:** Papierkorb, einzeln, mit Rückfrage.

## B – Start und Hintergrund

### B6 Launch Agents und Daemons

- **Ziel:** Zeigen, was automatisch startet, über die Login-Items (B5) hinaus. Gleichzeitig ein
  Check auf eingenistete Programme (Adware, Reste deinstallierter Software).
- **Bordmittel:** plist-Dateien in `~/Library/LaunchAgents`, `/Library/LaunchAgents`,
  `/Library/LaunchDaemons`; Status über `launchctl print gui/<uid>/<label>` bzw.
  `launchctl print system/<label>`; Signatur über `codesign -dv --verbose=2 <Programm>` (nur lokal).
- **Ansicht:** Label, Programm, läuft ja/nein, signiert von, Programm existiert noch ja/nein.
- **Aktion (zweite Stufe):** nur eigene Agents des Nutzers deaktivieren
  (`launchctl bootout gui/<uid>/<label>`), System-Daemons nicht anfassen.

### B19 Ruhezustand-Blocker und Weckgründe

- **Ziel:** „Warum schläft mein Mac nicht?“ und „Was hat ihn nachts geweckt?“
- **Bordmittel:** `pmset -g assertions` (wer blockiert gerade), `pmset -g log` gefiltert auf
  Wake- und Sleep-Einträge der letzten Tage.
- **Ansicht:** aktuelle Blocker mit Prozessname; Zeitleiste der Weckgründe.

### B20 Ressourcenfresser

- **Ziel:** Kurze Liste der Prozesse mit hoher CPU- oder RAM-Last.
- **Bordmittel:** `ps -Ao pid,pcpu,rss,comm` bzw. `top -l 1`.
- **Hinweis:** Niedrige Priorität, weil die Aktivitätsanzeige das schon kann.

## C – Sicherheit und Berechtigungen

### C9 Datenschutz-Berechtigungen

- **Ziel:** Welche Apps dürfen Kamera, Mikrofon, Bildschirmaufnahme, vollen Festplattenzugriff,
  Bedienungshilfen?
- **Problem:** Keine Schnittstelle von Apple. Daten liegen in der TCC-Datenbank, lesbar nur mit
  vollem Festplattenzugriff, Aufbau ändert sich zwischen macOS-Versionen.
- **Vorschlag:** Erst umsetzen, wenn das App-Paket signiert ist und Kai entschieden hat, ob
  fox_mymac vollen Festplattenzugriff bekommen soll. Ohne diesen: Links zu den Seiten unter
  Datenschutz & Sicherheit.

### C21 Sicherheits-Check

- **Ziel:** Ampel für die wichtigsten Schutzfunktionen, jeweils mit Link zur Systemeinstellung.
- **Bordmittel:** FileVault (`fdesetup status`), Firewall
  (`/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`), Gatekeeper
  (`spctl --status`), SIP (`csrutil status`), automatische Updates
  (`defaults read /Library/Preferences/com.apple.SoftwareUpdate`), Bildschirmsperre.
- **Hinweis:** Nur lesen, nichts ändern.

### C22 Konfigurationsprofile und MDM

- **Ziel:** Untergeschobene Profile erkennen (bekannter Angriffsweg).
- **Bordmittel:** `profiles list`, `profiles status -type enrollment`.

### C23 Systemerweiterungen

- **Ziel:** Netzwerkfilter, Endpoint-Security-Erweiterungen und Treiber mit Hersteller und Status.
- **Bordmittel:** `systemextensionsctl list`.

### C24 XProtect-Stand

- **Ziel:** Wann hat Apples eingebaute Malware-Erkennung zuletzt Updates bekommen?
- **Bordmittel:** `system_profiler SPInstallHistoryDataType -json`, gefiltert auf XProtect.

## D – Diagnose

### D25 Festplattengesundheit

- **Bordmittel:** SMART-Status aus `diskutil info disk0`; Dateisystem-Prüfung des Startvolumes
  im laufenden Betrieb mit `diskutil verifyVolume /`.
- **Hinweis:** Reparieren geht nur aus der Wiederherstellung; die App sagt das, statt es zu
  versuchen.

### D26 Absturzübersicht

- **Ziel:** „Programm X ist diese Woche fünfmal abgestürzt“, Kernel-Panics hervorheben.
- **Bordmittel:** `.ips`- und `.panic`-Dateien in `~/Library/Logs/DiagnosticReports` und
  `/Library/Logs/DiagnosticReports`, gruppiert nach App und Woche. Baut auf A3 auf.

### D27 Backup-Stand

- **Bordmittel:** `tmutil latestbackup`, `tmutil destinationinfo`.
- **Hinweis:** Kann vollen Festplattenzugriff brauchen; dann Hinweis statt Fehler.

### D28 Systembericht exportieren

- **Ziel:** D13 plus C21 als Text oder PDF für Support-Fälle.
- **Datenschutz:** Schalter „Seriennummer weglassen“, standardmäßig an.

### D29 Akku-Zustand

- **Bordmittel:** `system_profiler SPPowerDataType -json` (Ladezyklen, Zustand, Kapazität).
- **Hinweis:** Nur auf Macs mit Akku anzeigen.

## E – Wartung

### E30 Programme neu anmelden (LaunchServices)

- **Ziel:** Fehlende Einträge im „Öffnen mit“-Menü.
- **Bordmittel:** `lsregister` aus
  `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/`.
  Den kompletten Neuaufbau (`-kill`) hat Apple entfernt, möglich ist nur das erneute Anmelden (`-r`).

### E31 QuickLook-Cache zurücksetzen

- **Bordmittel:** `qlmanage -r cache`.

### E32 Finder, Dock und Menüleiste neu starten

- **Bordmittel:** `killall Finder`, `killall Dock`, `killall SystemUIServer`.

### E33 DNS-Cache leeren (Admin)

- **Bordmittel:** `dscacheutil -flushcache` und `killall -HUP mDNSResponder`, als ein fest
  verdrahteter Befehl mit Admin-Abfrage.

### E34 Spotlight neu indizieren (Admin)

- **Bordmittel:** Status mit `mdutil -s /` (ohne Admin), Neuaufbau mit `mdutil -E /` (Admin).
- **Hinweis:** Neuaufbau dauert lange und belastet das System; Rückfrage mit Warnung.

## F – Einstellungen

### F35 Versteckte Einstellungen mit Zurücksetzen

- **Ziel:** Nützliche Einstellungen, die in den Systemeinstellungen fehlen.
- **Beispiele:** Format und Ort von Bildschirmfotos (`com.apple.screencapture`), versteckte
  Dateien und Pfadleiste im Finder, Dateiendungen immer anzeigen, Verzögerung beim Ausblenden des
  Docks, keine `.DS_Store`-Dateien auf Netzlaufwerken
  (`com.apple.desktopservices DSDontWriteNetworkStores`).
- **Pflicht:** Ursprungswert vor dem Ändern speichern, „Zurücksetzen“ pro Einstellung und für
  alle. Danach Finder bzw. Dock neu starten (E32).

## A36, A37, G38 (geplant)

Speicher-Analyse mit Vorschlägen, Komplett-Scan mit Admin-Bestätigung und lokale KI sind in
`docs/design/analyse-scan-ki.md` beschrieben (Auftrag vom 2026-12-25).

## Bewusst nicht

- **Zugriffsrechte reparieren:** seit SIP überholt.
- **Periodische Wartungsskripte:** laufen auf aktuellem macOS nicht mehr.
- **System-Caches pauschal löschen:** bringt meist nichts, kostet beim nächsten Start Zeit.
- **RAM freigeben (`purge`) und „Mac beschleunigen“:** Kosmetik, macOS verwaltet den Speicher
  selbst.
- **Automatisches Aufräumen ohne Rückfrage.**

## Vorschlag für die Reihenfolge

Voraussetzung ist das App-Paket (W3).

1. **Sicherheitsübersicht:** C21, C22, C23, C24 und B6 nur lesend. Alles ohne Admin, gut testbar,
   hoher Nutzen.
2. **Alltagshilfe:** B19 und E30–E32.
3. **Speicher:** A2, A14, A15, A16.
4. **Diagnose:** D25, D26, D27, D29, danach D28.
5. **Später:** Admin-Aktionen (A17 löschen, E33, E34), C9, F35, A18, B20.
