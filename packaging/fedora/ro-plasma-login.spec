# Ro-KDE-Plasma-Login: the Ro-ASD login and lock screen UI.
# Provides the QML assets for plasma-login-manager (greeter) and kscreenlocker (lock screen).
# The patched greeter loads /usr/share/ro-plasma-login/greeter/Main.qml and the patched
# lock screen loads /usr/share/ro-plasma-login/lockscreen/LockScreen.qml.
# The three folders (common, greeter, lockscreen) must sit side by side because
# Main.qml imports "../common".
# Config: /etc/xdg/ro-plasma-loginrc with [General] Card=false (see README.md).
# tools/check-patches.sh already checks patches against the Plasma 6.8.4 tarballs.

# QML files keep their build time: with the default clamp every build of a day gets the same mtime,
# and Qt's QML disk cache (checked by source mtime only) keeps running the old compiled QML after an
# update — the greeter in /var/lib/plasmalogin/.cache, the lock screen in the user's cache.
%global clamp_mtime_to_source_date_epoch 0

Name:           ro-plasma-login
Version:        0.2.9
Release:        1.roasd1%{?dist}
Summary:        Ro-ASD login and lock screen UI for KDE Plasma
License:        GPL-3.0-or-later
URL:            https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login
Source0:        https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz

BuildArch:      noarch
BuildRequires:  gettext
BuildRequires:  python3
Requires:       ro-theme
# The Ro loaders that open these screens live in the patched builds from this repository.
# Weak: those builds are x86_64 only and Recommend this package back; a hard Requires
# left the noarch package unresolvable on aarch64 and made a cycle with them.
Recommends:     plasma-login-manager >= 6.8.4-1.roasd3
Recommends:     kscreenlocker >= 6.8.4-1.roasd2

%description
The Ro-ASD login and lock screen UI for KDE Plasma 6. This package installs the
QML components and assets under /usr/share/ro-plasma-login/ with the layout:

  /usr/share/ro-plasma-login/
  ├── common/          # shared components (RoLogin, RoGreeter, RoClock, RoAvatar, RoWeather, RoRoundButton, assets)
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
# Nothing to compile; the message catalogs are built in %%install.

%install
mkdir -p %{buildroot}%{_datadir}/ro-plasma-login
cp -r ui/common %{buildroot}%{_datadir}/ro-plasma-login/
cp -r ui/greeter %{buildroot}%{_datadir}/ro-plasma-login/
cp -r ui/lockscreen %{buildroot}%{_datadir}/ro-plasma-login/
cp -r ui/preview %{buildroot}%{_datadir}/ro-plasma-login/

mkdir -p %{buildroot}%{_sysconfdir}/xdg
install -Dm0644 packaging/fedora/ro-plasma-loginrc %{buildroot}%{_sysconfdir}/xdg/ro-plasma-loginrc

# Texts that KDE's own catalogs do not have
for po in po/*/%{name}.po; do
    lang=$(basename $(dirname $po))
    install -d %{buildroot}%{_datadir}/locale/$lang/LC_MESSAGES
    msgfmt -c -o %{buildroot}%{_datadir}/locale/$lang/LC_MESSAGES/%{name}.mo $po
done
%find_lang %{name}

%post
# Drop the greeter's compiled QML so the new files are used at the next login screen.
rm -rf /var/lib/plasmalogin/.cache/plasma-login-greeter/qmlcache || :

%files -f %{name}.lang
%license LICENSE
%config(noreplace) %{_sysconfdir}/xdg/ro-plasma-loginrc
%{_datadir}/ro-plasma-login/

%changelog
* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.9-1.roasd1
- Lock screen no longer crashes when a notification arrives after waking from
  sleep: the notification model now lives as long as the lock screen process

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.8-1.roasd1
- Quick settings: volume and brightness controls have accessible names

* Tue Dec 22 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.7-1.roasd1
- Lock screen texts use KDE's plasma_shell_org.kde.plasma.desktop catalog again:
  kscreenlocker_greet has no translation for them, so they stayed in English
- Battery, network and Wi-Fi/Bluetooth texts use the catalogs that translate them
- New ro-plasma-login catalog (Turkish, Spanish) for the texts KDE does not have:
  on-screen keyboard button, quick settings, notification times
- tests/check-translations.py checks every text against the catalog it names
- Light scheme: keep the wallpaper visible on the lock screen; it was washed out to
  plain white (RoWallpaperFader)
- Load the unlock page of accounts without a password (missing QtQuick.Layouts import)

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.6-1.roasd1
- plasma-login-manager and kscreenlocker are Recommends (>= roasd3 / roasd2): the
  Requires made a dependency cycle and could not resolve on aarch64

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.5-1.roasd1
- Previews for System Settings: ui/preview/LockScreenPreview.qml and GreeterPreview.qml
  draw the lock and login screens with unsaved values, without system data
  (Ro-KDE-SystemSettings Lock/Login Screen Appearance pages)
- RoOptions: overrides property, read before the files

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.4-1.roasd1
- Bluetooth status: use network-bluetooth-activated-symbolic (with network-bluetooth-symbolic
  fallback) instead of bluetooth-active-symbolic so Breeze renders the Bluetooth glyph
- Power confirmation dialog: darken backdrop from 60% to 85% opacity
- Bottom right: the Ro battery moves into the status row, right of the volume icon, sized like
  the other icons (new RoBattery labelFirst/showLabel/pillScale, RoQuickSettings showBattery);
  percentage hidden by default (ShowBatteryPercentage=true shows it, left of the icon)
- Power button 16 px from the bottom-right corner, 40 px on both screens

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.3-1.roasd1
- Login screen: use the shared RoQuickSettings panel for the status row with volume slider
  and status-only (always locked) Wi-Fi, Bluetooth and airplane mode tiles
- Login screen: replace KDE's stock footer battery with RoBattery at the bottom right,
  matching the lock screen placement next to the power menu
- Quick settings: add networkTogglesAllowed property (default true) so the login screen
  can keep network tiles locked regardless of QuickSettingsNetworkToggles

* Sun Dec 20 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.2-1.roasd1
- Quick settings: lock Wi-Fi, Bluetooth and airplane mode tiles by default so they are
  status-only (configurable with QuickSettingsNetworkToggles=false|true)
- Quick settings: move RoQuickSettings.qml to ui/common/ for reuse by the login screen,
  adding translationDomain, dndSupported and brightnessSupported properties
- Packaging: QML files keep their build time and %post drops the greeter's QML cache,
  so updates (e.g. the avatar fix) reach the real login screen (GitHub #16)

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.1-1.roasd1
- Login screen: keep clock and login form centred on the active screen across geometry changes
- Login screen: use bluetooth-active-symbolic without extra dimming in RoBluetoothStatus,
  matching the lock screen status row

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.2.0-1.roasd1
- Lock screen quick settings: replaced round toggles with two-column Control-Center-style
  labelled pill tiles filling the popup width
- Lock screen quick settings: moved volume and brightness sliders to the bottom by default
  (configurable with QuickSettingsSliders=bottom|top)
- Lock screen quick settings: added open/close animation (opacity, slide and scale on enter,
  opacity fade on exit) without animating popup coordinates
- Lock screen quick settings: glass background blurring the wallpaper behind the panel with
  tint opacity from QuickSettingsOpacity (default 30; "menu" follows breezerc MenuOpacity)
- Ro battery is vertical by default; BatteryStyle=horizontal for the horizontal pill
- Status row order unified to Wi-Fi/network, Bluetooth, airplane mode, Do Not Disturb, sound
- Lock screen: added Ro pill battery indicator (RoBattery) using BatteryControlModel with
  accent fill, low-charge color below 20%, and charging bolt

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.9-1.roasd1
- Login screen: power button moved above the footer so it no longer overlaps the battery
- Power strip is anchored to the left of the power button instead of a Popup; buttons no
  longer land on top of the close button or run off the screen edge
- Bluetooth is shown only while it is on (the missing bluetooth-disabled-symbolic icon is gone)

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.8-1.roasd1
- Lock screen: status row above the battery (Do Not Disturb, airplane mode, Bluetooth,
  network, sound); clicking it opens quick settings with volume, brightness and toggles
- Lock screen: notifications on the right in a scrollable list
- New settings: StatusPosition, NotificationPosition, ShowBluetooth, ShowQuickSettings,
  QuickSettings

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.7-1.roasd1
- Lock and login screen: network status at the top right (ShowNetwork)
- Lock screen: volume button with slider and mute (ShowVolume)
- Lock screen: notifications that arrive while locked, content hidden by default
  (ShowNotifications, NotificationContent, NotificationApps, NotificationBlockedApps)
- Lock screen: the stock Caps Lock warning no longer draws over the avatar

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.6-1.roasd1
- Lock screen: current weather under the clock, read from the Ro weather widget
  (~/.config/ro-weather-lockscreenrc); hidden when off, missing or older than 3 hours

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.5-1.roasd1
- Lock screen: fingerprint/smartcard hints and media controls sit under the password field
  instead of overlapping the form

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.4-1.roasd1
- Profile picture is drawn on real hardware (Breeze avatar shader instead of ShadowedTexture)
- Power strip opens to the left of the power button instead of sliding over it
- Lock screen offers Restart and Shut Down; both screens ask with Plasma's 30 second countdown
- Lock screen battery sits to the right of the power button

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.3-1.roasd1
- Require the patched plasma-login-manager and kscreenlocker that load the Ro screens

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.2-1.roasd1
- One power button opens a menu (sleep, restart, shut down, other user)
- Profile picture is drawn again (round crop with ShadowedTexture)

* Sat Dec 19 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.1-1.roasd1
- First release; the release workflow builds Source0 from the checked-out tree

* Fri Dec 18 2026 Ro-ASD Maintainers <maintainers@project-ro-asd.org> - 0.1.0-1.roasd1
- First package: Ro login and lock screen QML UI for KDE Plasma 6
  Installs common, greeter, and lockscreen under /usr/share/ro-plasma-login/
  Config file /etc/xdg/ro-plasma-loginrc with Card=false default