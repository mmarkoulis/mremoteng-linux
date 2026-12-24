#!/usr/bin/env bash
# Modified by telenavisiteam on 2026-12-24.
# Exercise the signed payload after a Finder-style copy, including paths with spaces.
set -euo pipefail
dmg="${1:?usage: test-dmg.sh path-to-dmg}"
work="$(mktemp -d)"
trap 'if [[ -n "${pid:-}" ]]; then kill "$pid" 2>/dev/null || true; fi; rm -rf "$work"' EXIT
hdiutil verify "$dmg"
hdiutil attach -nobrowse -readonly -mountpoint "$work/disk" "$dmg"
app="$work/Applications Test/mRemoteNG.app"
mkdir -p "$(dirname "$app")"
ditto "$work/disk/mRemoteNG.app" "$app"
hdiutil detach "$work/disk"
codesign --verify --deep --strict --verbose "$app"
bin="$app/Contents/MacOS"
xcrun vtool -show-build "$bin/libporta_pty.dylib" | grep -E 'minos 15\.0'
lipo "$bin/mRemoteNG.Avalonia" -verify_arch arm64
test -z "$(find "$bin" -name '*.dll')"
grep -Fq '"Porta.Pty/2.2.3"' "$app/Contents/Resources/mRemoteNG.Avalonia.deps.json"
cmp COPYING.txt "$app/Contents/Resources/COPYING.txt"
grep -Fq 'Porta.Pty/' "$app/Contents/Resources/ThirdPartyNotices.txt"
if [[ ${2:-} == --package-only ]]; then
    echo "Verified the ARM64 disk image and signatures; execution requires Apple Silicon."
    exit 0
fi
"$bin/mRemoteNG.Avalonia" --version
"$bin/mRemoteNG.Avalonia" --license | grep -F 'Version 2, June 1991'
mkdir "$work/home"
HOME="$work/home" "$bin/mRemoteNG.Avalonia" &
pid=$!
swift - "$pid" <<'SWIFT'
import Foundation
import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
for _ in 0..<60 {
    let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String:Any]] ?? []
    if windows.contains(where: {
        ($0[kCGWindowOwnerPID as String] as? Int) == pid && ($0[kCGWindowLayer as String] as? Int) == 0
    }) {
        print("mRemoteNG has an on-screen window")
        exit(0)
    }
    Thread.sleep(forTimeInterval: 0.5)
}
fatalError("No mRemoteNG window appeared")
SWIFT
kill "$pid"
wait "$pid" || true
unset pid

# Test the same rebuilt native terminal used by the DMG, including on macOS 15.
dotnet build mRemoteNG.Linux.slnf -c Release
cp "$bin/libporta_pty.dylib" mRemoteNG.Avalonia.Tests/bin/Release/net10.0/runtimes/osx-arm64/native/
dotnet test mRemoteNG.Linux.slnf -c Release --no-build --logger "console;verbosity=minimal"
