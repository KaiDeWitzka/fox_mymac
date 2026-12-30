#!/bin/bash
# Baut das App-Paket build/fox_mymac.app aus dem SwiftPM-Build.
# Das Bundle bekommt eine eigene Identität (CFBundleIdentifier), damit macOS
# Automation-Berechtigungen (Login-Items) sauber pro App vergeben kann.
set -euo pipefail
cd "$(dirname "$0")/.."

# Ab dem macOS-27-SDK ist @State ein Makro. Das Plugin dazu (SwiftUIMacros) liefert nur Xcode mit, nicht
# die Command Line Tools. Sind diese aktiv, baut das Skript mit einem installierten Xcode, ohne die
# Systemeinstellung (xcode-select) zu aendern.
if [ -z "${DEVELOPER_DIR:-}" ] && [[ "$(xcode-select -p 2>/dev/null || true)" == */CommandLineTools* ]]; then
  for xcode in "${XCODE_APPS_DIR:-/Applications}"/Xcode*.app/Contents/Developer; do
    if [ -d "$xcode" ]; then export DEVELOPER_DIR="$xcode"; break; fi
  done
  if [ -n "${DEVELOPER_DIR:-}" ]; then
    echo "Command Line Tools sind aktiv, baue mit $DEVELOPER_DIR"
  else
    echo "Hinweis: Kein Xcode gefunden. Mit den Command Line Tools ab macOS 27 scheitert der Bau an SwiftUIMacros." >&2
  fi
fi

swift build -c release

# Plausibilitätscheck: ohne gültige Bundle-ID meldet macOS linkd/AppIntents-Fehler (Code=4097)
plutil -lint App/Info.plist

APP="build/fox_mymac.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/fox_mymac" "$APP/Contents/MacOS/fox_mymac"
cp "App/Info.plist" "$APP/Contents/Info.plist"
# Commit eintragen ("+" = mit nicht committeten Aenderungen), damit sich Bauten derselben Version unterscheiden.
COMMIT="$(git rev-parse --short=7 HEAD 2>/dev/null || true)"
if [ -n "$COMMIT" ] && [ -n "$(git status --porcelain --untracked-files=no)" ]; then COMMIT="$COMMIT+"; fi
plutil -replace FoxCommit -string "$COMMIT" "$APP/Contents/Info.plist"
cp "App/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
# Texte und Hilfe je Sprache; ohne sie zeigt die App nur die deutschen Texte aus dem Code.
cp -R App/de.lproj App/en.lproj "$APP/Contents/Resources/"
plutil -lint App/*.lproj/*.strings

# Ad-hoc-Signatur fuer das ganze Paket. Ohne sie ist Info.plist nicht versiegelt, und macOS meldet
# eine heruntergeladene Kopie als "beschaedigt" (nicht freigebbar). Mit ihr laesst sich die App
# ueber Datenschutz & Sicherheit -> "Dennoch oeffnen" starten. Keine Apple-Notarisierung.
codesign --force --sign - --identifier dev.fox.foxmymac "$APP"
codesign --verify --strict --verbose=2 "$APP"
echo "App-Paket gebaut: $APP (Commit ${COMMIT:-unbekannt})"
