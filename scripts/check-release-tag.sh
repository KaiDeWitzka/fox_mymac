#!/usr/bin/env bash
# Prueft, ob ein Release-Tag zur App-Version passt, und gibt "release" oder "prerelease" aus.
# Erlaubt sind vX.Y.Z und Vorabversionen wie vX.Y.Z-beta.1; X.Y.Z muss der App-Version entsprechen.
# Aufruf: scripts/check-release-tag.sh <tag> <app-version>
set -euo pipefail

tag="${1:?Tag fehlt}"
version="${2:?App-Version fehlt}"

if [[ ! "$tag" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)(-[0-9A-Za-z]+(\.[0-9A-Za-z]+)*)?$ ]]; then
  echo "Tag $tag hat nicht die Form vX.Y.Z oder vX.Y.Z-beta.1" >&2
  exit 1
fi
if [[ "${BASH_REMATCH[1]}" != "$version" ]]; then
  echo "Tag $tag passt nicht zu Version $version in App/Info.plist. Erst die Version erhoehen und mergen, dann taggen." >&2
  exit 1
fi
if [[ -n "${BASH_REMATCH[2]:-}" ]]; then echo prerelease; else echo release; fi
