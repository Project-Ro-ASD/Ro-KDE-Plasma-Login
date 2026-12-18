#!/usr/bin/env bash
# The spec lists every file under ui/, matches VERSION, and the tarball source is correct.
set -euo pipefail
cd "$(dirname "$0")/.."
spec=packaging/fedora/ro-plasma-login.spec
version=$(tr -d '[:space:]' < VERSION)
spec_version=$(awk '/^Version:/ { print $2; exit }' "$spec")
[[ "$spec_version" == "$version" ]] || { echo "spec Version $spec_version != VERSION $version"; exit 1; }

# Check Source0 URL format
grep -q '^Source0:[[:space:]]*https://github.com/Project-Ro-ASD/Ro-KDE-Plasma-Login/archive/refs/tags/v%{version}\.tar\.gz#/%{name}-%{version}\.tar\.gz$' "$spec" \
  || { echo "spec Source0 does not match expected GitHub archive URL"; exit 1; }

# Check that every file under ui/ is covered by %files
ui_files=$(find ui -type f \( -name '*.qml' -o -name '*.png' -o -name 'qmldir' \) | sort)
missing=0
# Extract %files section content (between %files and %changelog)
files_section=$(awk '/^%files$/{flag=1; next} /^%changelog$/{flag=0} flag' "$spec")
for f in $ui_files; do
  # The file should be installed under /usr/share/ro-plasma-login/
  # In %files it appears with %{_datadir} macro
  installed_path="%{_datadir}/ro-plasma-login/${f#ui/}"
  # Check that the installed path appears in %files section
  if ! echo "$files_section" | grep -qF "$installed_path"; then
    echo "spec %files missing: $installed_path (from $f)"
    missing=1
  fi
done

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