#!/usr/bin/env bash
# Prueft, mit welchem Xcode scripts/build-app.sh baut. Alle Programme sind Attrappen, gebaut wird nichts.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP:?}"' EXIT
CLT=/Library/Developer/CommandLineTools
mkdir -p "$TMP/bin" "$TMP/leer" "$TMP/apps/Xcode.app/Contents/Developer" "$TMP/beta/Xcode-beta.app/Contents/Developer"
printf '#!/bin/sh\necho "$AKTIV"\n' > "$TMP/bin/xcode-select"
# Bricht absichtlich ab, damit das Skript nach der Auswahl endet.
printf '#!/bin/sh\necho "swift mit [${DEVELOPER_DIR:-}]"\nexit 7\n' > "$TMP/bin/swift"
chmod +x "$TMP/bin/xcode-select" "$TMP/bin/swift"

fehler=0
pruefe() { # Name, aktiver Pfad, Programme-Ordner, DEVELOPER_DIR, erwarteter Text
  local aus
  aus="$(env -u DEVELOPER_DIR PATH="$TMP/bin:$PATH" AKTIV="$2" XCODE_APPS_DIR="$3" ${4:+DEVELOPER_DIR="$4"} \
    bash scripts/build-app.sh 2>&1 || true)"
  if [[ "$aus" == *"$5"* ]]; then echo "ok: $1"; else echo "FEHLER: $1"; echo "$aus"; fehler=1; fi
}
pruefe "Command Line Tools aktiv, Xcode vorhanden" "$CLT" "$TMP/apps" "" "swift mit [$TMP/apps/Xcode.app/Contents/Developer]"
pruefe "nur Xcode-beta vorhanden" "$CLT" "$TMP/beta" "" "swift mit [$TMP/beta/Xcode-beta.app/Contents/Developer]"
pruefe "Xcode schon aktiv" "/Applications/Xcode.app/Contents/Developer" "$TMP/apps" "" "swift mit []"
pruefe "eigene Vorgabe bleibt" "$CLT" "$TMP/apps" "/eigenes" "swift mit [/eigenes]"
pruefe "kein Xcode: Hinweis" "$CLT" "$TMP/leer" "" "Hinweis: Kein Xcode gefunden"
exit "$fehler"
