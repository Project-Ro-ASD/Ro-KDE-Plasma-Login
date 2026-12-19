#!/usr/bin/env python3
"""Compare Fedora 44 with what the Ro Plasma Login packages are built and validated on.

Run inside a Fedora 44 system or container (needs dnf and python3-rpm). Prints one
line per finding as "<title>\t<body>"; no output means nothing to do. The
fedora-watch workflow opens one issue per new title.

- Fedora ships a newer plasma-login-manager than
  packaging/fedora/plasma-login-manager/baseline.json: rebase the loader patch.
  Ro-ASD repositories have priority, so Fedora's fixes reach users only through our rebuild.
- Fedora ships a newer kscreenlocker than
  packaging/fedora/kscreenlocker/baseline.json: rebase the loader patch.
- Fedora's Qt offers a different Qt_6.N_PRIVATE_API than baseline.json: rebuild,
  or that Qt update is blocked for users.
- Plasma, KDE Frameworks or Qt reach a major.minor the Ro screens were not
  validated against (ui/ screens). The loader then shows the stock KDE screens
  for those groups until a maintainer checks the Ro screens and raises "validated".
  This is never automatic.

updates-testing is checked too, to get days of warning before a stable push.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRIVATE = re.compile(r"libQt6Qml\.so\.6\(Qt_(6\.\d+)_PRIVATE_API\)\(64bit\)")
# Package whose version stands for each "validated" key.
VERSION_SOURCE = {"plasma": "plasma-workspace", "kf": "kf6-kirigami", "qt": "qt6-qtbase"}
SCREENS_CHECKLIST = """Ro ekranları bu sürümde doğrulanmadı; kanca o gruplar için stok KDE ekranlarını gösterecek.

Yapılacaklar:
- [ ] Yeni sürümü içeren Fedora 44 konteynerinde Ro paketlerini derle
- [ ] Bütün ekranları aç: QML hatası 0 olmalı
- [ ] Çevrilmemiş metin 0 olmalı
- [ ] Upstream'de bu sürümde değişen ekranları incele (yeni ayarlar Ro ekranına eklenmeli)
- [ ] Doğrulama sürümünü yükselt, sürüm çıkar
"""


def repoquery(repo, *args):
    cmd = ["dnf", "-q", "repoquery", "--disablerepo=*", f"--enablerepo={repo}", "--arch=x86_64,noarch", *args]
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.split()


def latest_version(repo, package):
    versions = repoquery(repo, "--latest-limit=1", "--qf=%{version}\n", package)
    return versions[0] if versions else None


def vercmp(a, b):
    import rpm  # python3-rpm, present on Fedora
    split = lambda evr: ("0", *evr.split("-", 1))
    return rpm.labelCompare(split(a), split(b))


def major_minor(version):
    return ".".join(version.split(".")[:2])


def check_package(base_path, package_name, display_name):
    """Check a single package for version updates."""
    base = json.loads(base_path.read_text())
    base_evr = base["fedora_nevr"].removeprefix(f"{package_name}-").removesuffix(".fc44")
    findings = []
    for repo in ("updates", "updates-testing"):
        for evr in repoquery(repo, "--latest-limit=1", "--qf=%{evr}\n", package_name):
            evr = evr.removesuffix(".fc44")
            if vercmp(evr, base_evr) > 0:
                findings.append((f"Fedora {display_name} {evr}",
                                 f"Fedora 44 {repo}: {package_name}-{evr}.fc44; taban {base['fedora_nevr']}.\n\n"
                                 f"Yamayı yeni sürüme uygula: {base_path.parent}/README.md."))
    return findings, base


def main():
    # Check plasma-login-manager
    plm_findings, plm_base = check_package(
        ROOT / "packaging/fedora/plasma-login-manager/baseline.json",
        "plasma-login-manager",
        "plasma-login-manager"
    )

    # Check kscreenlocker
    ksl_findings, ksl_base = check_package(
        ROOT / "packaging/fedora/kscreenlocker/baseline.json",
        "kscreenlocker",
        "kscreenlocker"
    )

    # Check Qt private API (same for both, use plasma-login-manager baseline)
    findings = plm_findings + ksl_findings
    for repo in ("updates", "updates-testing"):
        provides = repoquery(repo, "--latest-limit=1", "--provides", "qt6-qtdeclarative")
        for qt in sorted({m.group(1) for p in provides if (m := PRIVATE.fullmatch(p))}):
            if qt != plm_base.get("qt_private_api", "6.11"):  # fallback if not in baseline
                findings.append((f"Fedora Qt {qt} private API",
                                 f"Fedora 44 {repo} qt6-qtdeclarative Qt_{qt}_PRIVATE_API sağlıyor; bizim "
                                 f"paketler Qt_{plm_base.get('qt_private_api', '6.11')}_PRIVATE_API istiyor ve "
                                 "yeniden derlenene kadar bu Qt güncellemesini engeller.\n\nYeni Qt ile yeniden derle, "
                                 "apply-ro-asd-spec.py RELEASE_TAG'i artır, baseline.json qt_private_api'yi güncelle, yayımla."))

    # Check validated versions for Plasma/KF/Qt
    # Note: Ro-KDE-Plasma-Login doesn't have a skin-groups.json like System Settings,
    # but we can still check if Plasma/KF/Qt major.minor versions have changed
    # This would be a signal to validate the Ro greeter/lockscreen UI
    validated = {"plasma": {"6.8"}, "kf": {"6.8"}, "qt": {"6.11"}}  # hardcoded for now
    for repo in ("updates", "updates-testing"):
        for key, package in VERSION_SOURCE.items():
            version = latest_version(repo, package)
            if not version or key not in validated:
                continue
            if major_minor(version) not in validated[key]:
                findings.append((f"Ro ekranları {key} {major_minor(version)} doğrulaması",
                                 f"Fedora 44 {repo}: {package}-{version}; Ro ekranları {key} "
                                 f"{', '.join(sorted(validated[key]))} için doğrulandı.\n\n" + SCREENS_CHECKLIST))

    seen = set()
    for title, body in findings:
        if title not in seen:
            seen.add(title)
            print(f"{title}\t{json.dumps(body)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())