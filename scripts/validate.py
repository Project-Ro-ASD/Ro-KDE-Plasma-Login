#!/usr/bin/env python3
"""Ro-KDE-Plasma-Login repository contract validator."""
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
COMPONENT = "ro-plasma-login"
errors = []

for rel in ["README.md", "VERSION", "LICENSE",
            "packaging/fedora/ro-plasma-login.spec", "tests/check-spec.sh"]:
    if not (ROOT / rel).exists():
        errors.append(f"missing required file: {rel}")

version = (ROOT / "VERSION").read_text().strip() if (ROOT / "VERSION").exists() else ""
if not re.fullmatch(r"\d+\.\d+\.\d+", version):
    errors.append("VERSION must contain a semantic version such as 0.1.0")

# Check that all UI files exist and will be installed
ui_files = [
    "ui/common/RoLogin.qml",
    "ui/common/RoGreeter.qml",
    "ui/common/RoRoundButton.qml",
    "ui/common/RoPowerMenu.qml",
    "ui/common/RoClock.qml",
    "ui/common/RoAvatar.qml",
    "ui/common/RoWeather.qml",
    "ui/common/RoOptions.qml",
    "ui/common/RoNetworkStatus.qml",
    "ui/common/RoBluetoothStatus.qml",
    "ui/common/RoQuickSettings.qml",
    "ui/lockscreen/RoNotifications.qml",
    "ui/lockscreen/LockNotifications.qml",
    "ui/greeter/Main.qml",
    "ui/lockscreen/LockScreen.qml",
    "ui/lockscreen/LockScreenUi.qml",
    "ui/lockscreen/MainBlock.qml",
    "ui/lockscreen/PasswordSync.qml",
    "ui/lockscreen/NoPasswordUnlock.qml",
    "ui/lockscreen/MediaControls.qml",
    "ui/lockscreen/LockOsd.qml",
    "ui/lockscreen/qmldir",
    "ui/preview/LockScreenPreview.qml",
    "ui/preview/GreeterPreview.qml",
    "ui/preview/PreviewBattery.qml",
    "ui/preview/PreviewForm.qml",
    "ui/preview/PreviewRound.qml",
    "ui/preview/PreviewWallpaper.qml",
]
for rel in ui_files:
    if not (ROOT / rel).exists():
        errors.append(f"missing UI file: {rel}")

# Check rc file
rc_file = ROOT / "packaging" / "fedora" / "ro-plasma-loginrc"
if not rc_file.exists():
    errors.append("missing rc file: packaging/fedora/ro-plasma-loginrc")

# Check spec Version matches VERSION
spec = ROOT / "packaging" / "fedora" / "ro-plasma-login.spec"
if spec.exists():
    spec_version = ""
    for line in spec.read_text().splitlines():
        if line.startswith("Version:"):
            spec_version = line.split()[1]
            break
    if spec_version != version:
        errors.append(f"spec Version {spec_version} != VERSION {version}")

# Check for build leftovers
for pattern in ("*.orig", "*.rej", "*.rpm", "*.so"):
    for hit in ROOT.rglob(pattern):
        if ".work" not in hit.parts and ".git" not in hit.parts:
            errors.append(f"{hit.relative_to(ROOT)}: build or patch leftover must not be committed")

if errors:
    print("validation failed:")
    for e in errors:
        print(f"- {e}")
    sys.exit(1)
print("Ro-KDE-Plasma-Login repository contract: OK")