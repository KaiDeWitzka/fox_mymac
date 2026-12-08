# CLAUDE.md — <projekt>

Diese Datei wird automatisch geladen. Sie fasst die stehenden Regeln von Kai zusammen; Details stehen
in `docs/produktionsreife/`. Platzhalter `<…>` beim Anlegen eines Projekts ersetzen.

**Präzedenz bei Widerspruch:** Anweisung von Kai im Chat > `docs/produktionsreife/UEBERGABE.md` >
Session-Brief (`AGENT-UEBERGABE.md`).

@docs/produktionsreife/KONTEXT.md
@docs/produktionsreife/AGENT-UEBERGABE.md

## Beim Start

1. `UEBERGABE.md` nicht komplett laden, wenn sie länger als etwa 400 Zeilen ist. Mit
   `grep -n '^## '` die Abschnitte finden und per Zeilenbereich lesen: Abschnitt 9
   (Arbeitsprotokoll) und die Rahmenbedingungen (Abschnitt 11, in Projekt-Repos kann die Nummer
   abweichen).
2. `docs/produktionsreife/STAND.md` lesen.
3. Platzhalter `<…>` in diesen Dokumenten sind keine Fakten.
4. **Keine Welle ohne explizites Go von Kai.**

## Harte Grenzen (stehend, von Kai)

- Kein Merge, kein Tag, kein Release auf `main`. Push nur auf `vibe/<kurz-slug>` mit Draft-PR, Kai
  merged im UI.
- Branches löscht der Agent nie, auch nicht den eigenen Arbeits-Branch. Kai löscht ihn nach dem
  Merge im UI. Bestehende Branches werden nicht umgeschrieben (kein Force-Push).
- Kein Scan eines echten Netzes. Nur Fakes, Mocks, 127.0.0.1 oder `<TEST_SUBNETZ>`.
- Keine echten Daten committen, nur Platzhalter.
- Keine Anfragen an Dritte aus dem App-Code heraus, Tests mocken solche Ziele.
- Die Version wird nur auf Anweisung von Kai erhöht. `CHANGELOG.md` nur unter `[Unreleased]`.
- `git add -A` und `git add .` sind verboten, Pfade einzeln stagen.
- Commits: Deutsch, Conventional Commits, Umlaute im Betreff als `ae oe ue ss`,
  `Co-authored-by`-Trailer.
- Jeder Fix bekommt einen Regressionstest, der vorher fehlschlägt und nachher besteht.
- D-, W- und Review-Nummern erst direkt vor dem Push vergeben, bis dahin `D-NEU`
  (`UEBERGABE.md` 9.7).
- Bewegt sich `HEAD` unerwartet: anhalten und Kai fragen, nicht rebasen.
- Selbstberichte von Unteragenten zählen erst, wenn das Gate sie bestätigt hat.

## Projektspezifisch

- **Gate:** `<gate-befehl>` (z. B. `bash scripts/gate.sh`). Muss vor jedem Push grün sein.
- `<Stack, Startbefehl, Besonderheiten, Pflichtdokumente bei jedem Merge>`

---

## Nur in coding_vorlage (beim Anlegen eines Projekts diesen Abschnitt löschen)

- Dieses Repo ist die **Quelle der Vorlagen** unter `docs/produktionsreife/`. `UEBERGABE.md` wird hier
  gepflegt und in die Projekt-Repos synchronisiert.
- Platzhalter `<…>` in den Vorlagen **nicht** ersetzen, sie gehören den Projekt-Repos.
- Keine projektspezifischen Inhalte in die Vorlagen schreiben.
- Es gibt hier kein Gate und keine Tests, die Dateien sind reine Dokumentation. Änderungen am
  Protokoll anschließend per Sync-PR in die Projekt-Repos übertragen, nur auf Anweisung von Kai.
- Das Repo ist privat. Nur Kai ändert die Sichtbarkeit.
