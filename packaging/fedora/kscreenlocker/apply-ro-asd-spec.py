#!/usr/bin/env python3
"""Turn Fedora's kscreenlocker spec into the Ro-ASD rebuild spec.

Usage: python3 packaging/fedora/kscreenlocker/apply-ro-asd-spec.py <path/to/kscreenlocker.spec>

Adds only:
  - our patch (patches/kscreenlocker/0001-ro-lockscreen-loader.patch)
  - Recommends: ro-plasma-login (weak: the loader does nothing without it,
    and a hard Requires made it a dependency cycle with ro-plasma-login)
  - Provides: ro-plasma-login-loader = 1
  - the roasd2 release tag and a changelog entry
Fedora's own build steps, file list and dependencies are left untouched.
The spec is edited in place; run it on a fresh copy of Fedora's spec.
"""
from datetime import date
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[3]
RELEASE_TAG = "roasd2"
PATCH_DIR = ROOT / "patches" / "kscreenlocker"


def rpm_date():
    d = date.today()
    days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    return f"{days[d.weekday()]} {months[d.month - 1]} {d.day:02d} {d.year}"


def replace_once(text, old, new):
    if text.count(old) != 1:
        sys.exit(f"spec layout not recognised, expected exactly one: {old.strip()!r}")
    return text.replace(old, new)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    spec_path = Path(sys.argv[1])
    spec = spec_path.read_text()
    if "Ro-ASD" in spec:
        sys.exit("spec already contains Ro-ASD changes; start from Fedora's original spec")

    patches = sorted(PATCH_DIR.glob("*.patch"))
    if not patches:
        sys.exit("no patches found in patches/kscreenlocker")

    # Bump Release: 1%{?dist} -> 1.roasd1%{?dist}
    spec, n = re.subn(r"^(Release:\s*)(\d+)(%\{\?dist\})$", rf"\g<1>\g<2>.{RELEASE_TAG}\g<3>",
                      spec, count=1, flags=re.M)
    if n != 1:
        sys.exit("Release line not recognised")

    # Add patch entries after Source1 (or last Source line)
    lines = ["", "# Ro-ASD (Ro-KDE-Plasma-Login): lockscreen loader, see patches/kscreenlocker/"]
    lines += [f"Patch{i}: {p.name}" for i, p in enumerate(patches, start=100)]
    spec, n = re.subn(r"^(Source1:.*\n)", lambda m: m[1] + "\n".join(lines) + "\n", spec, count=1, flags=re.M)
    if n != 1:
        sys.exit("Source1 line not recognised")

    # Add Requires and Provides after the last BuildRequires line (before %description)
    # kscreenlocker doesn't have Requires in main package, so use BuildRequires as anchor
    buildrequires_lines = list(re.finditer(r"^BuildRequires:.*\n", spec, re.M))
    if not buildrequires_lines:
        sys.exit("no BuildRequires lines found")
    last_buildrequires = buildrequires_lines[-1]
    insert_pos = last_buildrequires.end()
    insert_text = "\nRecommends:    ro-plasma-login\n"
    insert_text += "# Ro-ASD: contract version of the Ro lockscreen loader this build understands\n"
    insert_text += "Provides:      ro-plasma-login-loader = 1\n"
    spec = spec[:insert_pos] + insert_text + spec[insert_pos:]

    # Add comment in %prep after %autosetup
    spec = replace_once(spec, "%autosetup -p1\n",
                        "%autosetup -p1\n"
                        "# Ro-ASD: no extra sources to copy\n")

    # Add changelog entry
    version = re.search(r"^Version:\s*(\S+)", spec, re.M)[1]
    release = re.search(r"^Release:\s*(\S+?)%\{\?dist\}", spec, re.M)[1]
    entry = (f"* {rpm_date()} Ro-ASD Maintainers <maintainers@project-ro-asd.org> - {version}-{release}\n"
             "- Ro-ASD rebuild: lockscreen loader (Ro-KDE-Plasma-Login)\n\n")
    spec = replace_once(spec, "%changelog\n", "%changelog\n" + entry)

    spec_path.write_text(spec)


if __name__ == "__main__":
    main()