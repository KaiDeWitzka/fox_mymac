#!/usr/bin/env bash
# Baut build/fox_mymac.dmg aus dem fertigen App-Paket (vorher scripts/build-app.sh ausfuehren).
# Inhalt: fox_mymac.app und ein Verweis auf "Programme" zum Hineinziehen.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/fox_mymac.app"
DMG="build/fox_mymac.dmg"
[ -d "$APP" ] || { echo "Fehlt: $APP (zuerst scripts/build-app.sh)" >&2; exit 1; }

STAGE="$(mktemp -d)"
MOUNT="$(mktemp -d)"
aufraeumen() {
  hdiutil detach "$MOUNT" -quiet 2>/dev/null || true
  rm -rf "${STAGE:?}"
  rmdir "${MOUNT:?}" 2>/dev/null || true
}
trap aufraeumen EXIT

# ditto behaelt Signatur und Bundle-Struktur bei.
ditto "$APP" "$STAGE/fox_mymac.app"
ln -s /Applications "$STAGE/Applications"

# hdiutil meldet auf CI-Runnern gelegentlich "Resource busy", deshalb bis zu drei Versuche.
for versuch in 1 2 3; do
  hdiutil create -volname "fox_mymac" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG" && break
  [ "$versuch" -lt 3 ] || exit 1
  sleep 5
done

# Gegenprobe: einhaengen, Signatur, Icon und Verweis pruefen.
hdiutil verify "$DMG"
hdiutil attach "$DMG" -nobrowse -readonly -mountpoint "$MOUNT"
codesign --verify --strict --verbose=2 "$MOUNT/fox_mymac.app"
[ -f "$MOUNT/fox_mymac.app/Contents/Resources/AppIcon.icns" ]
[ "$(readlink "$MOUNT/Applications")" = "/Applications" ]
echo "DMG gebaut: $DMG"
