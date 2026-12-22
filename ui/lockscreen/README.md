# Ro Lock Screen

This directory contains the Ro lock screen QML that replaces the KDE lock screen, with the same visual style as the Ro login greeter.

## Files

| Ro File | Adapted From | Notes |
|---------|--------------|-------|
| `LockScreen.qml` | `/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreen.qml` | Entry point; unchanged logic, only SPDX header updated. |
| `LockScreenUi.qml` | `.../LockScreenUi.qml` | Main UI. Reuses KDE authenticator/session/keyboard logic. Visuals replaced with Ro components: RoClock, RoAvatar, RoRoundButton, RoPowerMenu (single bottom-right power menu with Sleep, Hibernate, Switch User), RoQuickSettings (shared in `ui/common/`), glass card (when `roSettings.card`). Wallpaper fader kept. Texts keep KDE's `plasma_shell_org.kde.plasma.desktop` catalog; Ro's own texts use `ro-plasma-login` (`po/`). |
| `MainBlock.qml` | `.../MainBlock.qml` | Password block. Uses Ro-styled password field (radius 12, glass fill, highlight border) and RoRoundButton for unlock. Card background when `roSettings.card`. Action buttons (sleep/hibernate/switch user) kept as PlasmaComponents3.Button for consistency. Failable labels for fingerprint/smartcard retained. |
| `PasswordSync.qml` | `.../PasswordSync.qml` | Singleton for cross-screen password sync; unchanged except SPDX. |
| `LockOsd.qml` | `.../LockOsd.qml` | On-screen display for brightness/volume; unchanged except SPDX. |
| `MediaControls.qml` | `.../MediaControls.qml` | MPRIS media controls; unchanged except SPDX. |
| `NoPasswordUnlock.qml` | `.../NoPasswordUnlock.qml` | Passwordless unlock screen. Uses RoAvatar and centered layout matching Ro greeter. |
| `RoWallpaperFader.qml` | `org.kde.breeze.components` `WallpaperFader.qml` | Brightness factor of the light scheme; see below. |
| `qmldir` | `.../qmldir` | Exports PasswordSync singleton. |

## Intentionally Left Out / Differences

- **Drop shadows**: Removed entirely (Ro style uses no drop shadows). The KDE `DropShadow` on the clock is omitted.
- **Breeze components**: `Battery` (from `org.kde.breeze.components`) in footer kept (no Ro equivalent); `RejectPasswordAnimation` from `org.kde.breeze.components` kept for failed-attempt shake animation.
- **Session action buttons** (Sleep, Hibernate, Switch User) in `MainBlock`: Kept as `PlasmaComponents3.Button` rather than `RoRoundButton` because they are textual toolbar buttons, not icon-only round buttons.
- **Authentication type selector** (fingerprint, smartcard, etc.): Kept as KDE's `PlasmaComponents3.Button` row; not restyled to Ro because it appears only when multiple authenticators exist.
- **Virtual keyboard / keyboard layout footer**: Kept as KDE's `PlasmaComponents3.ToolButton` with containment masks for Fitts's law compliance.
- **RoWallpaperFader**: Copy of KDE's WallpaperFader; drives wallpaper cross-fade and clock/footer visibility. Only the light scheme's brightness factor differs (1.05 instead of 1.6), because 1.6 turned Ro's light wallpapers plain white.
- **Dawn scene**: Not included. The lock screen uses the system `wallpaper` item directly; `roSettings.background === "dawn"` is a greeter-only feature.
- **Multi-screen state sync** (`GreeterState`): Not needed; kscreenlocker handles single-screen lock screen state.

## Testing

Run the brace-balance test:

```bash
test -f ui/lockscreen/LockScreen.qml && for f in ui/common/*.qml ui/lockscreen/*.qml; do python3 -c "import sys; s=open(sys.argv[1]).read(); assert s.count('{')==s.count('}'), sys.argv[1]" $f || exit 1; done
```

Test in kscreenlocker:

```bash
kscreenlocker_greet --testing
```
