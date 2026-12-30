# Design: Verdachts-Check (Persistence & Quarantäne) – D30–D33

Stand 2026-12-30, Ergänzung zu `docs/use-cases.md`. **Kein klassischer Malware-Scanner** (Signaturen
sind Apples Job via XProtect/MRT, die fox_mymac nur anzeigt) und **keine Netzanfragen** (kein
Hash-Lookup). Alles nur lesend, Logik in `FoxMymacCore` mit Tests. Welle W17, eigener Branch,
nach Go von Kai.

## Umfang

| ID | Use Case | Quelle | Notiz |
| --- | --- | --- | --- |
| D30 | Persistence: cron-Jobs und periodische Skripte | `crontab -l`, `sudo -n crontab -l` nur lesend, `/etc/periodic`, `/var/at/tabs` | ohne sudo nur User-Crontab; System-Pfade nur anzeigen, nicht ändern |
| D31 | Quarantäne-Attribute auf Downloads | `xattr -l` auf `~/Downloads` (rekursiv, begrenzt) | `com.apple.quarantine` markiert = aus dem Netz geladen, nicht geöffnet |
| D32 | Auffällige Login-Items/LaunchAgents ohne Signatur oder mit verdächtigem Namen | vorhandenes B6 + `codesign --verify` / `codesign -dv` pro Eintrag | nur lesend; „unsigniert“ ist ein Verdacht, kein Beweis |
| D33 | Übersicht „Verdacht“ in der Diagnose/Sicherheit | Aggregation D30–D32 als Befunde (W10) | nie löschen, nur „Im Finder zeigen“ / „Eintrag anzeigen“ |

## Grundsätze

- **Nur lesend.** Keine Datei wird verschoben oder gelöscht; Papierkorb nur über SafeDeleter (W8) in
  erlaubten Ordnern, nie aus dem Verdachts-Check heraus.
- **Keine Netzanfragen**, auch keine Hash-Uploads.
- Befehle fest verdrahtet mit absolutem Pfad, Werte nur als argv (W1-Regel); Parser in
  FoxMymacCore mit Tests (Grenzfälle: leere crontab, xattr ohne Quarantine-Flag, Signatur „adhoc“).
- Ergebnis als Befunde mit Quelle und Datum; unklare Fälle = Hinweis, nicht Alarm.

## Abnahme

- Tests: Parser für crontab-/xattr-/codesign-Ausgaben inkl. kaputter Zeilen; keine Pfade anderer
  Benutzer; keine Lösch-Aktion im Codepfad.
- Manuell: Mac mit normaler Nutzung scannen; Verdachtsliste zeigt Bekanntes (z. B. eigene
  unsignierte Skripte) als „unsigniert“, XProtect-Stand bleibt sichtbar.
