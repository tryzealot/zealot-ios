"""Validate a release tag and write GitHub release notes from CHANGELOG.md."""

import argparse
from pathlib import Path
import re
import subprocess


VERSION = r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
REPOSITORY = "tryzealot/zealot-ios"


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def version_key(version):
    return tuple(map(int, version.split(".")))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag", help="Pushed tag, vX.Y.Z or X.Y.Z")
    parser.add_argument("notes", type=Path)
    args = parser.parse_args()

    match = re.fullmatch(rf"v?({VERSION})", args.tag)
    if not match:
        raise SystemExit(f"Invalid release tag {args.tag!r}. Expected vX.Y.Z or X.Y.Z.")
    version = match.group(1)

    version_file = Path("Zealot/Classes/Version.swift").read_text(encoding="utf-8")
    values = re.findall(r'^\s*public static let version = "([^"]+)"$', version_file, re.MULTILINE)
    if len(values) != 1 or not re.fullmatch(VERSION, values[0]):
        raise SystemExit('Version.swift must contain one public static let version = "X.Y.Z".')
    if values[0] != version:
        raise SystemExit(f"Tag {args.tag} does not match Version.swift ({values[0]}).")

    changelog = Path("CHANGELOG.md").read_text(encoding="utf-8")
    sections = re.split(r"^## ", changelog, flags=re.MULTILINE)[1:]
    entries = [section.partition("\n")[2].strip()
               for section in sections if section.partition("\n")[0].strip() == version]
    if len(entries) != 1 or not entries[0]:
        raise SystemExit(f"CHANGELOG.md must contain one non-empty '## {version}' section.")

    older = []
    for name in git("tag", "--list").splitlines():
        tag_match = re.fullmatch(rf"v?({VERSION})", name)
        if tag_match and tag_match.group(1) != version \
                and version_key(tag_match.group(1)) < version_key(version):
            older.append(name)
    base = max(older, key=lambda name: version_key(name.lstrip("v"))) if older else None

    notes = re.sub(r"^### ", "## ", entries[0], flags=re.MULTILINE)
    installation = (
        "## Installation\n\n"
        "Swift Package Manager:\n\n"
        "```swift\n"
        f'.package(url: "https://github.com/{REPOSITORY}.git", from: "{version}")\n'
        "```\n\n"
        "CocoaPods:\n\n"
        "```ruby\n"
        f"pod 'Zealot', '{version}'\n"
        "```\n"
    )
    if base:
        installation += (
            f"\n[Full Changelog](https://github.com/{REPOSITORY}/compare/"
            f"{base}...{args.tag})\n"
        )
    args.notes.write_text(f"{notes}\n\n{installation}", encoding="utf-8")
    print(f"Prepared release notes for {args.tag} from CHANGELOG.md.")


if __name__ == "__main__":
    main()
