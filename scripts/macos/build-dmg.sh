#!/usr/bin/env bash
# Modified by telenavisiteam on 2026-12-24.
# On macOS with .NET 10, Python 3 and the Xcode command line tools. Always targets Apple Silicon.
set -euo pipefail
[[ "$(uname -s)" == Darwin ]] || { echo "Requires macOS" >&2; exit 1; }
cd "$(dirname "$0")/../.."
out="${1:-$PWD/artifacts}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/image/mRemoteNG.app"
bin="$app/Contents/MacOS"
resources="$app/Contents/Resources"
mkdir -p "$resources" "$stage/mRemoteNG.iconset"
project=mRemoteNG.Avalonia/mRemoteNG.Avalonia.csproj
version="$(dotnet msbuild "$project" -p:RuntimeIdentifier=osx-arm64 -getProperty:Version)"
dotnet publish "$project" -c Release -r osx-arm64 --self-contained -o "$bin" -p:DebugType=None
sed "s/@VERSION@/$version/g" packaging/macos/Info.plist > "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
cp COPYING.txt CREDITS.md NOTICE.md "$resources/"
python3 scripts/linux/deb-copyright.py mRemoteNG.Avalonia/obj/project.assets.json osx-arm64 \
    "${NUGET_PACKAGES:-$HOME/.nuget/packages}" Contents/MacOS > "$resources/ThirdPartyNotices.txt"
python3 scripts/third-party.py "$bin/mRemoteNG.Avalonia.deps.json" \
    "${NUGET_PACKAGES:-$HOME/.nuget/packages}" >> "$resources/ThirdPartyNotices.txt"

# The 2.2.3 NuGet dylib targets macOS 26. Build the exact same shim for Sequoia.
grep -q '"Porta.Pty/2.2.3"' "$bin/mRemoteNG.Avalonia.deps.json"
curl -fsSL --retry 3 -o "$stage/porta_pty.c" \
    https://raw.githubusercontent.com/tomlm/Porta.Pty/0186b604bf40161f199823fe5cdb2dfa02c37bea/src/Porta.Pty.Native/porta_pty.c
echo "3c17cd848db1602c2d39070a0b9f9855c4f97b06346fed29a91c02c6f5f47a8f  $stage/porta_pty.c" | shasum -a 256 -c -
cp "$stage/porta_pty.c" "$resources/"
xcrun clang -dynamiclib -arch arm64 -mmacosx-version-min=15.0 -O2 -fvisibility=hidden \
    -install_name @rpath/libporta_pty.dylib "$stage/porta_pty.c" -o "$bin/libporta_pty.dylib"

for size in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((size * scale))
        suffix=""
        if [[ $scale == 2 ]]; then suffix=@2x; fi
        src="packaging/linux/icons/$pixels.png"
        if [[ ! -f "$src" ]]; then src=packaging/linux/icons/256.png; fi
        sips -z "$pixels" "$pixels" "$src" --out "$stage/mRemoteNG.iconset/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$stage/mRemoteNG.iconset" -o "$resources/mRemoteNG.icns"
# .NET 10.0.16's arm64 GC signature has mismatched timestamps (dotnet/dotnet#11831).
# Replacing it in place fails, so remove it from the staged copy before signing.
if grep -Fq '"runtimepack.Microsoft.NETCore.App.Runtime.osx-arm64/10.0.16"' "$bin/mRemoteNG.Avalonia.deps.json"; then
    codesign --remove-signature "$bin/libclrgc.dylib"
fi
for file in "$bin"/*.dylib "$bin/createdump" "$bin/mRemoteNG.Avalonia"; do
    lipo "$file" -verify_arch arm64
    codesign --force --sign - "$file"
    codesign --verify --strict "$file"
done
codesign --force --sign - "$app"
codesign --verify --strict --deep --verbose "$app"
if [[ "$(uname -m)" == arm64 ]]; then
    "$bin/mRemoteNG.Avalonia" --version | grep -Fx "mRemoteNG for macOS $version"
fi
ln -s /Applications "$stage/image/Applications"
dmg="mRemoteNG-$version-arm64.dmg"
hdiutil create -ov -volname mRemoteNG -srcfolder "$stage/image" -format UDZO "$out/$dmg"
(cd "$out" && shasum -a 256 "$dmg" > "$dmg.sha256")
