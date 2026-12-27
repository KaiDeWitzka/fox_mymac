#!/bin/bash
# Baut das App-Paket build/fox_mymac.app aus dem SwiftPM-Build.
# Das Bundle bekommt eine eigene Identität (CFBundleIdentifier), damit macOS
# Automation-Berechtigungen (Login-Items) sauber pro App vergeben kann.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release

# Plausibilitätscheck: ohne gültige Bundle-ID meldet macOS linkd/AppIntents-Fehler (Code=4097)
plutil -lint App/Info.plist

APP="build/fox_mymac.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/fox_mymac" "$APP/Contents/MacOS/fox_mymac"
cp "App/Info.plist" "$APP/Contents/Info.plist"
cp "App/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
# Texte und Hilfe je Sprache; ohne sie zeigt die App nur die deutschen Texte aus dem Code.
cp -R App/de.lproj App/en.lproj "$APP/Contents/Resources/"
plutil -lint App/*.lproj/*.strings

# Ad-hoc-Signatur fuer das ganze Paket. Ohne sie ist Info.plist nicht versiegelt, und macOS meldet
# eine heruntergeladene Kopie als "beschaedigt" (nicht freigebbar). Mit ihr laesst sich die App
# ueber Datenschutz & Sicherheit -> "Dennoch oeffnen" starten. Keine Apple-Notarisierung.
codesign --force --sign - --identifier dev.fox.foxmymac "$APP"
codesign --verify --strict --verbose=2 "$APP"
echo "App-Paket gebaut: $APP"
