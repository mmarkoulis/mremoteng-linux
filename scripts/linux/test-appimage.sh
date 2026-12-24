#!/usr/bin/env bash
# Modified by telenavisiteam on 2026-12-24.
# Test the portable build without installing anything or touching the user's desktop profile.
set -euo pipefail

image="$(realpath "$1")"
profile="$(mktemp -d)"
trap 'rm -rf "$profile"' EXIT
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data" XDG_STATE_HOME="$profile/state"
export APPIMAGE_EXTRACT_AND_RUN=1

"$image" --version | grep -F 'mRemoteNG for Linux'
if env -u DISPLAY "$image" > "$profile/nodisplay" 2>&1 || ! grep -q XWayland "$profile/nodisplay"; then
    echo "Missing display did not produce the expected diagnostic" >&2
    exit 1
fi

# Extract once so a timeout during the GUI check cannot leave a runtime extraction behind.
cd "$profile"
"$image" --appimage-extract > /dev/null
test -s squashfs-root/usr/share/doc/mremoteng/COPYING.txt
grep -Fq 'GNU LESSER GENERAL PUBLIC LICENSE' squashfs-root/usr/share/doc/mremoteng/AppImage-notices.txt
gzip -t squashfs-root/usr/share/doc/mremoteng/ThirdPartyNotices.txt.gz
status=0
timeout 15s xvfb-run -a ./squashfs-root/AppRun || status=$?
file="$XDG_DATA_HOME/mRemoteNG/confCons.xml"
if [[ $status != 124 || ! -s "$file" || $(stat -c %a "$file") != 600 ]]; then
    echo "Desktop startup failed or the new file is not private (exit $status)." >&2
    exit 1
fi
echo "AppImage started and created a private connection file."
