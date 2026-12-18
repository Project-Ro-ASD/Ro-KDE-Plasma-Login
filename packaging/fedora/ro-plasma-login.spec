# Ro-KDE-Plasma-Login: the Ro-ASD login and lock screen UI.
# Provides the QML assets for plasma-login-manager (greeter) and kscreenlocker (lock screen).
# The patched greeter loads /usr/share/ro-plasma-login/greeter/Main.qml and the patched
# lock screen loads /usr/share/ro-plasma-login/lockscreen/LockScreen.qml.
# The three folders (common, greeter, lockscreen) must sit side by side because
# Main.qml imports "../common".
# Config: /etc/xdg/ro-plasma-loginrc with [General] Card=false (see README.md).
# tools/check-patches.sh already checks patches against the Plasma 6.8.4 tarballs.

Name:           ro-plasma-login
Version:        0.1.0
Release:        1.roasd1%{?dist}
Summary:        Ro-ASD login and lock screen UI for KDE Plasma
License:        GPL-3.0-or-later
URL:            https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login
Source0:        https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

BuildArch:      noarch
BuildRequires:  python3
Requires:       ro-theme

%description
The Ro-ASD login and lock screen UI for KDE Plasma 6. This package installs the
QML components and assets under /usr/share/ro-plasma-login/ with the layout:

  /usr/share/ro-plasma-login/
  ├── common/          # shared components (RoLogin, RoGreeter, RoClock, RoAvatar, RoRoundButton, assets)
  ├── greeter/         # plasma-login-manager entry point (Main.qml)
  └── lockscreen/      # kscreenlocker entry point (LockScreen.qml, LockScreenUi.qml, ...)

The patched plasma-login-manager and kscreenlocker (packaged separately) load
greeter/Main.qml and lockscreen/LockScreen.qml respectively. Main.qml imports
"../common", so the three folders must be siblings.

A configuration file /etc/xdg/ro-plasma-loginrc controls the glass card style:
  [General]
  Card=false

%prep
%autosetup -p1 -n Ro-KDE-Plasma-Login-%{version}

%build
# No compilation needed; pure QML and assets.

%install
mkdir -p %{buildroot}%{_datadir}/ro-plasma-login
cp -r ui/common %{buildroot}%{_datadir}/ro-plasma-login/
cp -r ui/greeter %{buildroot}%{_datadir}/ro-plasma-login/
cp -r ui/lockscreen %{buildroot}%{_datadir}/ro-plasma-login/

mkdir -p %{buildroot}%{_sysconfdir}/xdg
install -Dm0644 packaging/fedora/ro-plasma-loginrc %{buildroot}%{_sysconfdir}/xdg/ro-plasma-loginrc

%files
%license LICENSE
%config(noreplace) %{_sysconfdir}/xdg/ro-plasma-loginrc
%{_datadir}/ro-plasma-login/common/RoLogin.qml
%{_datadir}/ro-plasma-login/common/RoGreeter.qml
%{_datadir}/ro-plasma-login/common/RoRoundButton.qml
%{_datadir}/ro-plasma-login/common/RoClock.qml
%{_datadir}/ro-plasma-login/common/RoAvatar.qml
%{_datadir}/ro-plasma-login/common/assets/ro-asd-logo-white.png
%{_datadir}/ro-plasma-login/greeter/Main.qml
%{_datadir}/ro-plasma-login/lockscreen/LockScreen.qml
%{_datadir}/ro-plasma-login/lockscreen/LockScreenUi.qml
%{_datadir}/ro-plasma-login/lockscreen/MainBlock.qml
%{_datadir}/ro-plasma-login/lockscreen/PasswordSync.qml
%{_datadir}/ro-plasma-login/lockscreen/NoPasswordUnlock.qml
%{_datadir}/ro-plasma-login/lockscreen/MediaControls.qml
%{_datadir}/ro-plasma-login/lockscreen/LockOsd.qml
%{_datadir}/ro-plasma-login/lockscreen/qmldir

%changelog
* Fri Dec 18 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.0-1.roasd1
- First package: Ro login and lock screen QML UI for KDE Plasma 6
  Installs common, greeter, and lockscreen under /usr/share/ro-plasma-login/
  Config file /etc/xdg/ro-plasma-loginrc with Card=false default