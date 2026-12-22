#!/usr/bin/env python3
"""Every i18nd* text in ui/ (previews aside) is translated in the catalog it names.

Usage: tests/check-translations.py [LOCALE_DIR]

KDE's catalogs are read in Turkish from LOCALE_DIR (default /usr/share/locale), our own
from po/*/ro-plasma-login.po. A missing catalog is skipped, unless LOCALE_DIR is given (CI).
"""
import ast
import gettext
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
OWN = "ro-plasma-login"
TOKEN = re.compile(r'''//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|\w+|\S''', re.S)


class Missing(gettext.NullTranslations):
    """Fallback that answers None, so an untranslated text differs from one translated as itself."""
    def gettext(self, *args): return None
    ngettext = pgettext = npgettext = gettext


def calls(text):
    """Yield (line, function suffix, arguments) for each i18n call; an argument is a string or None."""
    tokens = [(m.start(), m[0]) for m in TOKEN.finditer(text) if not m[0].startswith(("//", "/*"))]
    for i, (pos, name) in enumerate(tokens[:-1]):
        if not re.fullmatch(r"i18nd?c?p?", name) or tokens[i + 1][1] != "(":
            continue
        args, depth = [[]], 0
        for _, tok in tokens[i + 2:]:
            if tok in ")]}":
                if depth == 0:
                    break
                depth -= 1
            if tok == "," and depth == 0:
                args.append([])
                continue
            if tok in "([{":
                depth += 1
            args[-1].append(tok)
        literals = ["".join(ast.literal_eval(t) for t in arg if t != "+")
                    if arg and all(t[0] in "\"'+" for t in arg) else None for arg in args]
        yield text.count("\n", 0, pos) + 1, name[4:], literals


def lookup(catalog, suffix, texts):
    """The translation of texts ([context,] text [, plural]), or None."""
    function = {"d": "gettext", "dc": "pgettext", "dp": "ngettext", "dcp": "npgettext"}[suffix]
    return getattr(catalog, function)(*texts, *([2] if "p" in suffix else []))


def load(path):
    with open(path, "rb") as f:
        catalog = gettext.GNUTranslations(f)
    catalog.add_fallback(Missing())
    return catalog


strict = len(sys.argv) > 1
locale_dir = Path(sys.argv[1] if strict else "/usr/share/locale")
errors, skipped, checked = [], set(), 0

own = {}
if shutil.which("msgfmt"):
    with tempfile.TemporaryDirectory() as tmp:
        for po in sorted(ROOT.glob(f"po/*/{OWN}.po")):
            mo = Path(tmp) / f"{po.parent.name}.mo"
            subprocess.run(["msgfmt", "-c", "-o", mo, po], check=True)
            own[po.relative_to(ROOT)] = load(mo)
upstream = {}

for qml in sorted((ROOT / "ui").rglob("*.qml")):
    rel = qml.relative_to(ROOT)
    if rel.parts[1] == "preview":
        continue
    for line, suffix, args in calls(qml.read_text(encoding="utf-8")):
        where = f"{rel}:{line}"
        if not suffix.startswith("d"):
            errors.append(f"{where}: i18n{suffix}() names no catalog, use i18nd{suffix}()")
            continue
        domain, texts = args[0], args[1:1 + len(suffix)]
        if domain is None or len(texts) < len(suffix) or None in texts:
            errors.append(f"{where}: catalog and text must be plain strings")
            continue
        if domain == OWN:
            catalogs = own
        else:
            mo = locale_dir / "tr" / "LC_MESSAGES" / f"{domain}.mo"
            if mo not in upstream and mo.is_file():
                upstream[mo] = load(mo)
            catalogs = {mo: upstream[mo]} if mo in upstream else {}
        if not catalogs:
            skipped.add(domain)
            continue
        checked += 1
        for name, catalog in catalogs.items():
            if not lookup(catalog, suffix, texts):
                errors.append(f"{where}: {name} does not translate {texts}")

if strict:
    errors += [f"catalog not found: {domain}" for domain in sorted(skipped)]
elif skipped:
    print("skipped, catalog not installed: " + ", ".join(sorted(skipped)))
if errors:
    print("untranslated texts:")
    for e in errors:
        print(f"- {e}")
    sys.exit(1)
print(f"Translations: {checked} texts OK")
