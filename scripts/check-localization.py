#!/usr/bin/env python3
"""Prüft die Übersetzungen in App/*.lproj.

Ohne Argument: gleiche Schlüssel und gleiche Platzhalter in allen Sprachen.
Mit Ordner: zusätzlich gegen die .stringsdata-Dateien, die der Swift-Compiler mit
-emit-localized-strings schreibt. So fällt jeder Text im Code auf, der keine Übersetzung hat.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LINE = re.compile(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$')
SPEC = re.compile(r"%(?:\d+\$)?(?:lld|ld|d|@|lf|f)")
ESCAPES = {"n": "\n", '"': '"', "\\": "\\"}


def unescape(text):
    return re.sub(r"\\(.)", lambda m: ESCAPES[m[1]], text)


def load(language):
    path = ROOT / "App" / f"{language}.lproj" / "Localizable.strings"
    table = {}
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line or line.startswith("/*"):
            continue
        match = LINE.match(line)
        if not match:
            sys.exit(f"{path.name} ({language}) Zeile {number} ist nicht lesbar: {line}")
        key, value = unescape(match[1]), unescape(match[2])
        if key in table:
            sys.exit(f"{language}: Schlüssel doppelt: {key}")
        table[key] = value
    return table


def compiler_keys(folder):
    files = list(pathlib.Path(folder).rglob("*.stringsdata"))
    if not files:
        sys.exit(f"Keine .stringsdata-Dateien in {folder}")
    keys = set()
    for file in files:
        for entries in json.loads(file.read_text(encoding="utf-8")).get("tables", {}).values():
            keys.update(entry["key"] for entry in entries)
    return keys


def has_words(key):
    return re.search(r"[^\W\d_]{2,}", SPEC.sub("", key)) is not None


def main():
    german, english = load("de"), load("en")
    problems = [f"nur in einer Sprache: {key}" for key in sorted(german.keys() ^ english.keys())]
    for language, table in (("de", german), ("en", english)):
        for key, value in table.items():
            if not value.strip():
                problems.append(f"{language}: leer: {key}")
            if sorted(SPEC.findall(key)) != sorted(SPEC.findall(value)):
                problems.append(f"{language}: andere Platzhalter: {key} -> {value}")
    if len(sys.argv) > 1:
        used = {key for key in compiler_keys(sys.argv[1]) if has_words(key)}
        problems += [f"nicht übersetzt: {key}" for key in sorted(used - english.keys())]
        problems += [f"nicht mehr benutzt: {key}" for key in sorted(english.keys() - used)]
    if problems:
        sys.exit("\n".join(problems))
    print(f"{len(english)} Texte in beiden Sprachen vollständig.")


if __name__ == "__main__":
    main()
