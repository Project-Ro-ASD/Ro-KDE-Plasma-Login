#!/usr/bin/env bash
# Prepare a disposable fedora:44 container for building and testing.
# The fedora image installs only English %lang files; the Ro skin merges the
# upstream Turkish catalogs at build time and the tests read them, so every
# language is installed here.
set -euo pipefail
[[ -f /run/.containerenv || -f /.dockerenv ]] || { echo 'Run in a disposable container.' >&2; exit 1; }
echo '%_install_langs all' > /etc/rpm/macros.zz-ro-install-langs
dnf install -y git python3 python3-pyyaml gettext rpm-build rpmdevtools rpmlint cpio \
    dnf5-plugins kf6-rpm-macros desktop-file-utils dbus-daemon \
    xorg-x11-server-Xvfb ImageMagick glibc-langpack-tr
git config --global --add safe.directory "${GITHUB_WORKSPACE:-$PWD}"
