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

Ayar: `/etc/xdg/ro-plasma-loginrc` (`[General]` varsayılanları: `Card=false`, `ShowNetwork=true`, `ShowVolume=true`, `ShowQuickSettings=true`, `ShowNotifications=true`, `NotificationPosition=right`, `StatusPosition=bottom-right`, `ShowBluetooth=true`, `QuickSettings=wifi,bluetooth,airplane,dnd,brightness`, `QuickSettingsSliders=bottom`, `NotificationContent=hidden`, `NotificationApps=`, `NotificationBlockedApps=`).
`NotificationContent` `hidden`, `summary` veya `full` olabilir; `NotificationApps` / `NotificationBlockedApps` virgülle ayrılmış masaüstü girişi (`org.telegram.desktop`) ya da uygulama adlarıdır (`Telegram`); boş izin listesi tüm uygulamalara izin verir. `NotificationPosition` `left` veya `right`; `StatusPosition` `bottom-right`, `top-right`, `top-left`, `bottom-left` veya `clock` olabilir (giriş ekranı `clock` değerini saat yoksa `top-right` gibi kullanır). `QuickSettings` virgülle ayrılmış döşeme listesidir (`dnd`, `wifi`, `bluetooth`, `airplane`, `brightness`); `brightness` parlaklık satırını gösterir (parlaklık yoksa gizlenir); `QuickSettingsSliders` `bottom` (varsayılan) veya `top` olabilir; `ShowQuickSettings` tanımlı değilse eski `ShowVolume` değeri geriye dönük kullanılır. `ShowBluetooth` Bluetooth durum öğesini açar; adaptör yoksa öğe gizlenir. Kullanıcı kendi değerlerini `~/.config/ro-plasma-loginrc` içine yazabilir; giriş ekranı yalnız `/etc/xdg` dosyasını okur. Bildirimler ve hızlı ayarlar yalnız kilit ekranında, bildirimler kilitlendikten sonra gelenler gösterilir.
Hızlı ayarlar panelinin cam saydamlığı `breezerc` (`~/.config/breezerc`, yoksa `/etc/xdg/breezerc`) içindeki `[Style] MenuOpacity` değerini (30-100 aralığına sıkıştırılmış, yoksa 75) izler.
