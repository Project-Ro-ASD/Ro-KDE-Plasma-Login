#!/usr/bin/env bash
# Ro kilit ekranını ekran dışında açar; QML yüklenemezse (yamalı greeter KDE ekranına dönerse) başarısız olur.
# Kullanım: tools/try-lockscreen.sh [out.png] [stock]   (stock: karşılaştırma için KDE'nin kilit ekranı)
# Yamalı greeter: RO_KSL_GREET (varsayılan ~/.local/share/ro-dev/kscreenlocker_greet-ro; dev grab kancası içerir).
set -u
cd "$(dirname "$0")/.."
greet=${RO_KSL_GREET:-$HOME/.local/share/ro-dev/kscreenlocker_greet-ro}
out=${1:-$(mktemp -d)/lockscreen.png}
log=$(mktemp)
[ -x "$greet" ] || { echo "greeter yok: $greet"; exit 2; }
(
  ulimit -c 0
  export KDE_DEBUG=1 QT_QPA_PLATFORM=offscreen:configfile=$PWD/tools/offscreen.json QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1
  export RO_PLASMA_LOGIN_GRAB=$out RO_PLASMA_LOGIN_GRAB_MS=4000
  [ "${2:-}" = stock ] || export RO_PLASMA_LOGIN_LOCKSCREEN_QML=$PWD/ui/lockscreen/LockScreen.qml
  timeout -k 3 25 dbus-run-session -- "$greet" --testing
) >"$log" 2>&1 </dev/null
grep -E "ui/(lockscreen|common)/.*\.qml|Ro lockscreen" "$log" | sort -u
if grep -q "Ro lockscreen failed" "$log"; then echo "FAIL: Ro kilit ekranı yüklenemedi"; exit 1; fi
# KDE'nin kendi ekranında da görülen uyarılar dışında Ro dosyalarından gelen her hata başarısızlıktır
if grep -E "ui/(lockscreen|common)/" "$log" | grep -v -E "onPamTimeoutChanged" | grep -q -E "Error|Unable|undefined|anchors on an item|is not a|non-existent|Cannot"; then
  echo "FAIL: Ro QML çalışma hataları var"; exit 1
fi
[ -s "$out" ] || { echo "FAIL: görüntü alınamadı"; exit 1; }
echo "ok: $out"
