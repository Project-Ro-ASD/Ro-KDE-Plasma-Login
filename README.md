# Ro-KDE-Plasma-Login

Ro-ASD giriş ekranı (plasma-login-manager) ve kilit ekranı (kscreenlocker) için Ro arayüzü.

- `patches/plasma-login-manager/`: giriş ekranına küçük yükleyici yaması. `/usr/share/ro-plasma-login/greeter/Main.qml`
  varsa onu yükler; yükleme hata verirse KDE'nin kendi ekranına döner. `--test` kipinde `RO_PLASMA_LOGIN_QML`
  ile başka bir dosya denenebilir.
- `patches/kscreenlocker/`: kilit ekranı için aynı yükleyici (`/usr/share/ro-plasma-login/lockscreen/`).
- `ui/common/`: iki ekranın ortak Ro bileşenleri (saat, avatar, giriş kutusu, yuvarlak düğme).
- `ui/greeter/`, `ui/lockscreen/`: ekranların giriş dosyaları.
- `tools/`: deneme araçları (konteynerde ekran dışı çizim ve görüntü alma; `dev-0001-grab-hook.patch` yalnız deneme içindir,
  pakete girmez).

Ayar: `/etc/xdg/ro-plasma-loginrc` (`[General] Card=false`, `ShowNetwork=true`, `ShowVolume=true` varsayılan).
