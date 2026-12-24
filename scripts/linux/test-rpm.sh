#!/usr/bin/env bash
# Modified by telenavisiteam on 2026-12-24.
# Run as root inside a disposable Fedora container. Installs and removes mremoteng.
set -euo pipefail

rpm_file="$(realpath "$1")"
version="$(rpm -qp --qf '%{VERSION}' "$rpm_file")"
dnf -y --setopt=install_weak_deps=False install "$rpm_file" xorg-x11-server-Xvfb dejavu-sans-fonts
rpm -V mremoteng
test -s /usr/share/licenses/mremoteng/COPYING.txt
test -s /usr/share/licenses/mremoteng/ThirdPartyNotices.txt.gz
test "$(mremoteng --version)" = "mRemoteNG for Linux $version"

profile="$(mktemp -d)"
export HOME="$profile" XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_STATE_HOME="$profile/state"
export DISPLAY=:98
Xvfb "$DISPLAY" -screen 0 1280x1024x24 -nolisten tcp -noreset &
server=$!
trap 'kill "$server" 2>/dev/null || true; rm -rf "$profile"' EXIT
for _ in {1..100}; do
    [[ -S /tmp/.X11-unix/X98 ]] && break
    sleep 0.1
done
status=0
timeout 10s mremoteng || status=$?
file="$XDG_DATA_HOME/mRemoteNG/confCons.xml"
if [[ $status != 124 || ! -s "$file" || $(stat -c %a "$file") != 600 ]]; then
    echo "Desktop startup failed or the new file is not private (exit $status)." >&2
    exit 1
fi

dnf -y remove mremoteng
test ! -L /usr/bin/mremoteng
test ! -d /usr/lib64/mremoteng
test -s "$file"
echo "RPM installation, desktop startup, removal and profile retention passed."
