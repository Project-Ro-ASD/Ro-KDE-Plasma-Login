#!/usr/bin/env bash
# The spec installs ui/{common,greeter,lockscreen,preview}, matches VERSION, and the tarball source is correct.
set -euo pipefail
cd "$(dirname "$0")/.."
spec=packaging/fedora/ro-plasma-login.spec
version=$(tr -d '[:space:]' < VERSION)
spec_version=$(awk '/^Version:/ { print $2; exit }' "$spec")
[[ "$spec_version" == "$version" ]] || { echo "spec Version $spec_version != VERSION $version"; exit 1; }

# Check Source0 URL format
grep -q '^Source0:[[:space:]]*https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login/archive/refs/tags/v%{version}\.tar\.gz#/%{name}-%{version}\.tar\.gz$' "$spec" \
  || { echo "spec Source0 does not match expected GitHub archive URL"; exit 1; }

# The whole tree is owned as one directory, so new files under ui/ need no spec change
files_section=$(awk '/^%files( |$)/{flag=1; next} /^%changelog$/{flag=0} flag' "$spec")
missing=0
echo "$files_section" | grep -qx '%{_datadir}/ro-plasma-login/' || { echo "spec %files must own %{_datadir}/ro-plasma-login/"; missing=1; }
for d in common greeter lockscreen preview; do
  [[ -d "ui/$d" ]] || { echo "ui/$d missing"; missing=1; }
  grep -q "cp -r ui/$d " "$spec" || { echo "spec %install does not copy ui/$d"; missing=1; }
done

# Our own message catalogs (po/) are installed with their %lang tags
grep -qx '%find_lang %{name}' "$spec" && grep -qx '%files -f %{name}.lang' "$spec" \
  || { echo "spec must install the ro-plasma-login catalogs with %find_lang"; missing=1; }

# Also check the rc file (uses %{_sysconfdir} macro)
rc_installed="%{_sysconfdir}/xdg/ro-plasma-loginrc"
if ! echo "$files_section" | grep -qF "%config(noreplace) $rc_installed"; then
  echo "spec %files missing: %config(noreplace) $rc_installed"
  missing=1
fi

[[ "$missing" -eq 0 ]] || exit 1

# Check changelog exists
grep -q '^%changelog' "$spec" || { echo "spec missing %changelog"; exit 1; }

# Check license
grep -q '^License:[[:space:]]*GPL-3.0-or-later' "$spec" || { echo "spec License must be GPL-3.0-or-later"; exit 1; }

# Check BuildArch noarch
grep -q '^BuildArch:[[:space:]]*noarch' "$spec" || { echo "spec BuildArch must be noarch"; exit 1; }

# Check Release format
grep -q '^Release:[[:space:]]*1\.roasd1%{?dist}' "$spec" || { echo "spec Release must be 1.roasd1%{?dist}"; exit 1; }

# Check Requires ro-theme
grep -q '^Requires:[[:space:]]*ro-theme' "$spec" || { echo "spec Requires must include ro-theme"; exit 1; }

echo "Spec check passed."