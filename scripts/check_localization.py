#!/usr/bin/env python3
"""Verify that every Strings.Key exists in every bundled language.

Run from CI (`.github/workflows/ios-build.yml`) and locally with:
    python scripts/check_localization.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STRINGS = ROOT / "VocalCoach" / "Localization" / "Strings.swift"
LANGUAGES = ("arabic", "english", "german")
LOCALES = ("ar", "en", "de")


def extract_dictionary(source: str, name: str) -> dict:
    marker = f"private static let {name}:"
    start = source.find(marker)
    if start < 0:
        raise SystemExit(f"error: dictionary '{name}' not found in {STRINGS}")

    rest = source[start + len(marker):]
    end = rest.find("private static let ")
    if end < 0:
        end = rest.find("static func text")
    if end < 0:
        end = len(rest)

    return dict(re.findall(r'\.(\w+):\s*"((?:[^"\\]|\\.)*)"', rest[:end]))


def main() -> int:
    source = STRINGS.read_text(encoding="utf-8")

    key_block = re.search(r"enum Key: String, CaseIterable \{(.*?)\n    \}", source, re.S)
    if not key_block:
        print("error: could not locate the Strings.Key enum", file=sys.stderr)
        return 1

    keys = re.findall(r"case\s+(\w+)", key_block.group(1))
    if not keys:
        print("error: Strings.Key enum is empty", file=sys.stderr)
        return 1

    failed = False

    for name in LANGUAGES:
        entries = extract_dictionary(source, name)
        missing = [key for key in keys if key not in entries]
        extra = [key for key in entries if key not in keys]

        status = "ok" if not missing and not extra else "FAIL"
        print(f"{name:8s} {len(entries):4d} entries  {status}")

        if missing:
            print(f"  missing: {', '.join(missing)}")
            failed = True
        if extra:
            print(f"  unknown: {', '.join(extra)}")
            failed = True

    for locale in LOCALES:
        path = ROOT / "VocalCoach" / "Resources" / f"{locale}.lproj" / "InfoPlist.strings"
        if not path.exists():
            print(f"FAIL missing {path.relative_to(ROOT)}")
            failed = True
            continue

        content = path.read_text(encoding="utf-8")
        for required in ("CFBundleDisplayName", "NSMicrophoneUsageDescription"):
            if required not in content:
                print(f"FAIL {path.relative_to(ROOT)} is missing {required}")
                failed = True
        print(f"{locale + '.lproj':8s} InfoPlist.strings  ok")

    if failed:
        return 1

    print(f"all {len(keys)} keys present in {len(LANGUAGES)} languages")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
