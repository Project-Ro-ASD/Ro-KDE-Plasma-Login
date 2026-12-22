# Katkı kuralları

- QML in `ui/` targets Qt 6 / Plasma 6.8 (Fedora 44). Keep the KDE login logic (GreeterState sync, Authenticator
  handling) intact; only change presentation.
- Use Ro tokens (`file:///usr/share/ro-theme/qml/org/ro/theme`: RoTokens, RoBrand) where a token exists; font Inter;
  no drop shadows; radii 8/12/18/24.
- Text visible to users goes through i18nd*() with a catalog that really translates it, with the same context and text:
  first KDE's own (`plasma_shell_org.kde.plasma.desktop` for the lock screen, `plasma_login` for the greeter; never
  `kscreenlocker_greet`, it lacks these texts). If no KDE catalog has it, use `ro-plasma-login` and add the text to
  every `po/*/ro-plasma-login.po`. `tests/check-translations.py` checks this against the Turkish catalogs.
- Do not edit `patches/` unless the task says so. Do not add build systems or CI unless asked.
- Comments may be Turkish (house style); keep them short.
