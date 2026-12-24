# Modified by telenavisiteam on 2026-12-24.
# Repository URL updated by mmarkoulis on 2026-12-24.
# Use a freshly built Debian package containing all bundled license notices.
%global debug_package %{nil}
%global __brp_strip %{nil}
%global __brp_strip_comment_note %{nil}
%global __provides_exclude_from ^%{_libdir}/mremoteng/
# libmscordbi links to this private .NET library in the same directory.
%global __requires_exclude ^libmscordaccore\\.so\\(
%global _build_id_links none

Name:           mremoteng
Version:        0.1.2
Release:        1
Summary:        Tabbed SSH, RDP and VNC connection manager
License:        GPL-2.0-only AND MIT
URL:            https://github.com/mmarkoulis/mremoteng-linux
Source0:        %{name}_%{version}_amd64.deb
Source1:        COPYING.txt
ExclusiveArch:  x86_64
BuildRequires:  binutils, tar, xz
Requires:       openssh-clients, fontconfig, libicu, openssl-libs, hicolor-icon-theme
Requires:       libX11, libXcursor, libXext, libXfixes, libXi, libXrandr, libICE, libSM
Recommends:     freerdp >= 2:3, xdg-utils
Suggests:       virt-viewer, telnet

%description
Community Linux port of mRemoteNG. Organize connections in folders, open
remote sessions in tabs and share connection files with Windows mRemoteNG.
The application includes its own .NET runtime and uses X11 or XWayland.

%install
mkdir -p %{buildroot}%{_libdir}
ar p %{SOURCE0} data.tar.xz | tar -xJ -C %{buildroot} \
    ./usr/lib/mremoteng ./usr/bin/mremoteng ./usr/share/applications \
    ./usr/share/icons ./usr/share/metainfo ./usr/share/doc/mremoteng
mv %{buildroot}/usr/lib/mremoteng %{buildroot}%{_libdir}/
ln -sfn ../lib64/mremoteng/mRemoteNG.Avalonia %{buildroot}%{_bindir}/mremoteng
install -Dm644 %{SOURCE1} %{buildroot}%{_licensedir}/%{name}/COPYING.txt
cd %{buildroot}%{_docdir}/%{name}
mv copyright NOTICE.md CREDITS.md.gz ThirdPartyNotices.txt.gz %{buildroot}%{_licensedir}/%{name}/
rm changelog.gz

%check
test -x %{buildroot}%{_bindir}/mremoteng

%files
%{_bindir}/mremoteng
%{_libdir}/mremoteng
%{_datadir}/applications/io.github.keithmarex.mremoteng.desktop
%{_datadir}/icons/hicolor/*/apps/io.github.keithmarex.mremoteng.png
%{_datadir}/metainfo/io.github.keithmarex.mremoteng.metainfo.xml
%license %{_licensedir}/%{name}

%changelog
* Thu Dec 24 2026 mmarkoulis <77585713+mmarkoulis@users.noreply.github.com> - 0.1.2-1
- Package the mRemoteNG Linux beta for Fedora x86-64.
