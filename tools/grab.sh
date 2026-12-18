#!/bin/bash
# usage (in container): grab.sh <out.png> [ro-qml-path|stock] [lang] [ms]
ulimit -c 0
out=$1; qml=${2:-stock}; lang=${3:-tr_TR.UTF-8}; ms=${4:-3500}
export QT_QPA_PLATFORM=offscreen:configfile=/w/plm-work/offscreen.json QT_QUICK_BACKEND=software LANG=$lang LANGUAGE=${lang%%.*} QT_QPA_PLATFORMTHEME=kde
export XDG_RUNTIME_DIR=/tmp/xrg; mkdir -p -m700 $XDG_RUNTIME_DIR
export QT_FORCE_STDERR_LOGGING=1 RO_PLASMA_LOGIN_GRAB=$out RO_PLASMA_LOGIN_GRAB_MS=$ms
[ "$qml" != stock ] && export RO_PLASMA_LOGIN_QML=$qml
dbus-run-session -- timeout 30 /w/plm-work/build/bin/plasma-login-greeter --test 2>&1 | grep -v -E "dbus-daemon|portal|^$|Gtk-WARNING|fuse" | tail -15
