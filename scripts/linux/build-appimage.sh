#!/usr/bin/env bash
# Modified by telenavisiteam on 2026-12-24.
# Reuse the self-contained binaries, desktop entry and licence notices from the Debian build.
# Usage: bash scripts/linux/build-appimage.sh path/to/mremoteng_VERSION_ARCH.deb path/to/runtime-ARCH
set -euo pipefail

if [[ $# != 2 || $(dpkg-deb -f "$1" Package) != mremoteng ]]; then
    echo "Usage: $0 mremoteng_VERSION_ARCH.deb runtime-ARCH" >&2
    exit 2
fi

deb="$(realpath "$1")"
runtime="$(realpath "$2")"
version="$(dpkg-deb -f "$deb" Version)"
# AppImage/type2-runtime fedfad5. Reject a mismatched runtime before putting it in the executable.
case "$(dpkg-deb -f "$deb" Architecture)" in
    amd64) arch=x86_64; digest=617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46 ;;
    arm64) arch=aarch64; digest=9a72a744d221576c9347ec074243acc5c3c7568896b12714e0e82e9f0bf47900 ;;
    *) echo "Unsupported architecture" >&2; exit 2 ;;
esac
echo "$digest  $runtime" | sha256sum --check

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/AppDir"
dpkg-deb -x "$deb" "$app"
test -s "$app/usr/share/doc/mremoteng/ThirdPartyNotices.txt.gz" || {
    echo "Rebuild the Debian package with the bundled dependency notices first." >&2
    exit 1
}
id=io.github.keithmarex.mremoteng
ln -s usr/bin/mremoteng "$app/AppRun"
ln -s "usr/share/applications/$id.desktop" "$app/$id.desktop"
ln -s "usr/share/icons/hicolor/256x256/apps/$id.png" "$app/$id.png"
ln -s "$id.png" "$app/.DirIcon"
repo="$(cd "$(dirname "$0")/../.." && pwd)"
cp "$repo/COPYING.txt" "$repo/packaging/linux/AppImage-notices.txt" "$app/usr/share/doc/mremoteng/"

mksquashfs "$app" "$stage/image" -noappend -all-root -comp zstd -no-progress -quiet
out="$(dirname "$deb")/mRemoteNG-$version-$arch.AppImage"
cat "$runtime" "$stage/image" > "$stage/package"
chmod 755 "$stage/package"
mv "$stage/package" "$out"
echo "$out"
