#!/usr/bin/env bash
# Build Ro-ASD's rebuild of a Fedora 44 package (Fedora spec + patches/<name>/*.patch) in a
# disposable Fedora 44 container. Usage: build-rebuild.sh NAME OUTPUT_DIR
# NAME is plasma-login-manager or kscreenlocker. Leaves every binary RPM except debuginfo
# and debugsource, plus the SRPM, in OUTPUT_DIR. RO_FAST_BUILD=1 skips the debuginfo split
# (test builds only; release builds keep Fedora's settings).
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
name="${1:?package name}"
out="${2:?output directory}"
[[ -f /run/.containerenv || -f /.dockerenv ]] || { echo 'Run in a disposable container.' >&2; exit 1; }
[[ "$(rpm -E '%{fedora}')" == 44 ]]
# Fedora's spec downloads from %{stable_kf6}; without kf6-rpm-macros the URL stays literal.
[[ "$(rpm -E '%{stable_kf6}')" != '%{stable_kf6}' ]] || { echo 'Install kf6-rpm-macros (tests/prepare-fedora44.sh).' >&2; exit 1; }

pkg="$repo/packaging/fedora/$name"
[[ -f "$pkg/$name.spec.fedora" ]] || { echo "No such rebuild: $name" >&2; exit 1; }
top="${RPMBUILD_TOPDIR:-$repo/.work/$name}"
[[ ! -e "$top/RPMS" ]] || { echo "Use a fresh RPMBUILD_TOPDIR: $top" >&2; exit 1; }
mkdir -p "$top"/{SPECS,SOURCES,RPMS,SRPMS} "$out"
out="$(cd "$out" && pwd)"

spec="$top/SPECS/$name.spec"
cp "$pkg/$name.spec.fedora" "$spec"
# Fedora's own extra sources and patches, then Ro's patches.
[[ -d "$pkg/fedora" ]] && cp "$pkg"/fedora/* "$top/SOURCES/"
cp "$repo"/patches/"$name"/*.patch "$top/SOURCES/"

read -r source0 sha nevr < <(python3 -c 'import json,sys; b=json.load(open(sys.argv[1])); print(b["source0"], b["source0_sha256"], b["fedora_nevr"])' "$pkg/baseline.json")
# KDE's download redirector picks a random mirror; retry, then fall back to the
# tarball and signature inside Fedora's SRPM. The SHA256 from baseline.json decides either way.
for attempt in 1 2 3; do
    [[ -f "$top/SOURCES/$source0" && -f "$top/SOURCES/$source0.sig" ]] && break
    spectool -g -C "$top/SOURCES" -S "$spec" || true
done
if [[ ! -f "$top/SOURCES/$source0" || ! -f "$top/SOURCES/$source0.sig" ]]; then
    srpm_dir="$(mktemp -d)"
    dnf download --source --destdir "$srpm_dir" "$nevr"
    (cd "$top/SOURCES" && rpm2cpio "$srpm_dir"/*.src.rpm | cpio -idmu --quiet "$source0" "$source0.sig")
fi
echo "$sha  $top/SOURCES/$source0" | sha256sum -c -

python3 "$pkg/apply-ro-asd-spec.py" "$spec"
# fedora:44 ships systemd-standalone-tmpfiles, which conflicts with the systemd build dependency.
dnf builddep -y --allowerasing "$spec"

extra=()
[[ "${RO_FAST_BUILD:-0}" == 1 ]] && extra+=(--define 'debug_package %{nil}')
rpmbuild -ba --define "_topdir $top" --define 'dist .fc44' "${extra[@]}" "$spec"

find "$top/RPMS" -name '*.rpm' ! -name '*-debuginfo-*' ! -name '*-debugsource-*' -exec cp {} "$out/" \;
cp "$top"/SRPMS/"$name"-*.src.rpm "$out/"
# Every Ro patch must be in the SRPM; the release suffix marks the rebuild.
for p in "$repo"/patches/"$name"/*.patch; do
    rpm -qpl "$out"/"$name"-*.src.rpm | grep -qxF "$(basename "$p")" || { echo "SRPM lacks $(basename "$p")" >&2; exit 1; }
done
for f in "$out"/*.rpm; do
    [[ "$(rpm -qp --qf '%{RELEASE}' "$f")" =~ \.roasd[0-9]+\.fc44$ ]] || { echo "Not a Ro rebuild: $f" >&2; exit 1; }
done
ls -l "$out"
