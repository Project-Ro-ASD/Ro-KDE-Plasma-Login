#!/usr/bin/env bash
# Every patch under patches/<project>/ applies with --fuzz=0 to the Plasma 6.8.4 tarball of that project.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
rc=0
for dir in patches/*/; do
  project=$(basename "$dir")
  ls "$dir"*.patch >/dev/null 2>&1 || continue
  url="https://download.kde.org/stable/plasma/6.8.4/$project-6.8.4.tar.xz"
  curl --connect-timeout 10 --max-time 180 --retry 4 --retry-delay 10 --retry-connrefused -fsSL -o "$work/$project.tar.xz" "$url"
  tar -xf "$work/$project.tar.xz" -C "$work"
  for p in "$dir"*.patch; do
    if patch -d "$work/$project-6.8.4" -p1 --fuzz=0 --no-backup-if-mismatch -s < "$p"; then
      echo "ok   $p"
    else
      echo "FAIL $p"; rc=1
    fi
  done
done
exit $rc
