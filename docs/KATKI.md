# Katkı kuralları

- QML in `ui/` targets Qt 6 / Plasma 6.8 (Fedora 44). Keep the KDE login logic (GreeterState sync, Authenticator
  handling) intact; only change presentation.
- Use Ro tokens (`file:///usr/share/ro-theme/qml/org/ro/theme`: RoTokens, RoBrand) where a token exists; font Inter;
  no drop shadows; radii 8/12/18/24.
- Text visible to users goes through i18nd("plasma_login", ...) (greeter) or i18nd("kscreenlocker_greet", ...) (lock screen).
- Do not edit `patches/` unless the task says so. Do not add build systems or CI unless asked.
- Comments may be Turkish (house style); keep them short.
