#!/usr/bin/env python3
"""Collect original notices from the exact published NuGet packages and .NET runtime."""
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def collect(deps, cache):
    seen = set()
    runtime = False
    for name, metadata in sorted(deps["libraries"].items()):
        if metadata["type"] == "project":
            continue
        package, version = name.lower().split("/")
        if metadata["type"] == "runtimepack":
            package = package[len("runtimepack."):]
            runtime = True
        directory = cache / package / version
        spec = ET.parse(directory / (package + ".nuspec"))
        license_node = spec.find(".//{*}license")
        if license_node is None or not (
            (license_node.get("type") == "expression" and license_node.text == "MIT")
            or (package == "unicode.net" and license_node.get("type") == "file")
        ):
            sys.exit(f"Review license and notices before shipping {name}")
        print(f"\n=== {name} ===")
        print(spec.findtext(".//{*}copyright") or spec.findtext(".//{*}authors"))
        print("MIT (see the package copyright file for the common permission notice)")
        repo = spec.find(".//{*}repository")
        if repo is not None:
            print("Source:", repo.get("url"), repo.get("commit"))
        files = [f for f in sorted(directory.iterdir()) if f.is_file() and
                 re.match(r"(?i)^(licen[cs]e|copying|notice|third[-_ ]?party[-_ ]?notices?)(\.|$)", f.name)]
        if metadata["type"] == "runtimepack" and not any("notice" in f.name.lower() for f in files):
            sys.exit("Missing .NET third-party notices")
        for file in files:
            text = file.read_text(encoding="utf-8-sig")
            if text not in seen:
                print(f"\n--- {file.name} ---\n{text}")
                seen.add(text)
    if not runtime:
        sys.exit("Expected a self-contained publish with a runtime pack")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: third-party.py published.deps.json NuGet-package-directory")
    collect(json.loads(Path(sys.argv[1]).read_text(encoding="utf-8-sig")), Path(sys.argv[2]))
