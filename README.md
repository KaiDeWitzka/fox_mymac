# coding_vorlage

Template für neue Coding-Projekte von Kai. Flow: `<projekt-repo>` → Runtipi-Store (`foxhole`) direkt.

## Struktur

- `CLAUDE.md` — wird von Claude Code automatisch geladen, bindet `KONTEXT.md` und
  `AGENT-UEBERGABE.md` ein und fasst Präzedenz und harte Grenzen zusammen (generische Vorlage mit
  Platzhaltern; der Abschnitt „Nur in coding_vorlage“ ist beim Anlegen eines Projekts zu löschen)
- `docs/produktionsreife/UEBERGABE.md` — normatives Arbeitsprotokoll für Agenten (Abschnitte 9–11; in
  Projekt-Repos als Abschnitt 9/10 eines größeren Übergabedokuments eingebettet, Platzhalter `<…>`
  ersetzen)
- `docs/produktionsreife/KONTEXT.md` — Standard-Kontextfenster, das alle teilnehmenden KIs als erste
  Nachricht in einem neuen Chat bekommen
- `docs/produktionsreife/AGENT-UEBERGABE.md` — Session-Brief für neue Chats (nur für neue Chats, nicht
  normativ)
- `docs/produktionsreife/review.md` — Vorlage für Review-Runden (Autor → Reviewer → Autor, siehe
  UEBERGABE 9.6)
- `docs/produktionsreife/STAND.md` — Vorlage Kampagnenstand (max. eine Seite, siehe UEBERGABE 9.8)

## Neues Projekt starten

1. Repo aus dieser Vorlage anlegen.
2. `CLAUDE.md` und `docs/produktionsreife/` übernehmen und alle Platzhalter (`<…>`) ersetzen. In
   `CLAUDE.md` den Abschnitt „Nur in coding_vorlage“ löschen.
3. Ersten Chat mit dem Text aus `KONTEXT.md` starten; Wellen erst nach Go von Kai beginnen.
