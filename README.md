# Ro-KDE-Plasma-Login

Ro-ASD giriş ekranı (plasma-login-manager) ve kilit ekranı (kscreenlocker) için Ro arayüzü.

- `patches/plasma-login-manager/`: giriş ekranına küçük yükleyici yaması. `/usr/share/ro-plasma-login/greeter/Main.qml`
  varsa onu yükler; yükleme hata verirse KDE'nin kendi ekranına döner. `--test` kipinde `RO_PLASMA_LOGIN_QML`
  ile başka bir dosya denenebilir.
- `patches/kscreenlocker/`: kilit ekranı için aynı yükleyici (`/usr/share/ro-plasma-login/lockscreen/`).
- `ui/common/`: iki ekranın ortak Ro bileşenleri (saat, avatar, giriş kutusu, yuvarlak düğme, hızlı ayarlar).
- `ui/greeter/`, `ui/lockscreen/`: ekranların giriş dosyaları.
- `tools/`: deneme araçları (konteynerde ekran dışı çizim ve görüntü alma; `dev-0001-grab-hook.patch` yalnız deneme içindir,
  pakete girmez).

Ayar: `/etc/xdg/ro-plasma-loginrc` (`[General]` varsayılanları: `Card=false`, `ShowNetwork=true`, `ShowVolume=true`, `ShowQuickSettings=true`, `ShowNotifications=true`, `NotificationPosition=right`, `StatusPosition=bottom-right`, `ShowBluetooth=true`, `QuickSettings=wifi,bluetooth,airplane,dnd,brightness`, `QuickSettingsSliders=bottom`, `QuickSettingsOpacity=30`, `QuickSettingsNetworkToggles=false`, `BatteryStyle=vertical`, `ShowBatteryPercentage=false`, `NotificationContent=hidden`, `NotificationApps=`, `NotificationBlockedApps=`).
`NotificationContent` `hidden`, `summary` veya `full` olabilir; `NotificationApps` / `NotificationBlockedApps` virgülle ayrılmış masaüstü girişi (`org.telegram.desktop`) ya da uygulama adlarıdır (`Telegram`); boş izin listesi tüm uygulamalara izin verir. `NotificationPosition` `left` veya `right`; `StatusPosition` `bottom-right`, `top-right`, `top-left`, `bottom-left` veya `clock` olabilir (giriş ekranı `clock` değerini saat yoksa `top-right` gibi kullanır). `QuickSettings` virgülle ayrılmış döşeme listesidir (`dnd`, `wifi`, `bluetooth`, `airplane`, `brightness`); `brightness` parlaklık satırını gösterir (parlaklık yoksa gizlenir); `QuickSettingsSliders` `bottom` (varsayılan) veya `top` olabilir; `ShowQuickSettings` tanımlı değilse eski `ShowVolume` değeri geriye dönük kullanılır. `ShowBluetooth` Bluetooth durum öğesini açar; adaptör yoksa öğe gizlenir. Kullanıcı kendi değerlerini `~/.config/ro-plasma-loginrc` içine yazabilir; giriş ekranı yalnız `/etc/xdg` dosyasını okur. Bildirimler yalnız kilit ekranında (kilitlendikten sonra gelenler) gösterilir. Hızlı ayarlar iki ekranda da kullanılır; giriş ekranında Wi-Fi, Bluetooth ve uçak modu her zaman kilitlidir (salt okunur), rahatsız etme ve parlaklık gösterilmez.
Hızlı ayarlar paneli camdır: arkadaki duvar kâğıdı bulanıklaşır, üstündeki koyu katmanın opaklığı `QuickSettingsOpacity` (20-100, varsayılan 30) ile ayarlanır; `QuickSettingsOpacity=menu` Ro menü saydamlığını (`breezerc` `[Style] MenuOpacity`) izler. `BatteryStyle` giriş ve kilit ekranındaki Ro pil simgesinin yönüdür: `vertical` (varsayılan) ya da `horizontal`.
