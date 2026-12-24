#!/usr/bin/env bash
# Archive the committed desktop sources, shared artwork, test fixtures and build recipes.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:?usage: bash scripts/source-archive.sh output.tar.gz}"
git archive --format=tar.gz --prefix=mRemoteNG/ -o "$out" HEAD -- \
    .gitattributes .github/workflows COPYING.txt NOTICE.md CREDITS.md README.md \
    global.json Directory.Packages.props mRemoteNG.sln mRemoteNG.Linux.slnf \
    mRemoteNG.{Avalonia,Core,FileTransfer,Vnc}{,.Tests} mRemoteNG/{Icons,Resources} \
    mRemoteNGTests/{Resources,TestHelpers} packaging scripts
tar -tzf "$out" > "$out.list"
trap 'rm -f "$out.list"' EXIT
for file in COPYING.txt NOTICE.md CREDITS.md scripts/linux/build-deb.sh \
            scripts/linux/build-appimage.sh packaging/rpm/mremoteng.spec \
            mRemoteNG.Avalonia/mRemoteNG.Avalonia.csproj; do
    grep -Fxq "mRemoteNG/$file" "$out.list"
done
