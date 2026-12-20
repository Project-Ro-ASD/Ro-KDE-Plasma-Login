// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtCore

// Ro ekran ayarları: önce kullanıcının dosyası, sonra /etc/xdg, en son varsayılan true.
Item {
    id: root
    visible: false

    // Giriş ekranında boş kalır; yalnız /etc/xdg/ro-plasma-loginrc okunur
    property url userFile: ""
    readonly property url systemFile: "file:///etc/xdg/ro-plasma-loginrc"
    readonly property url userStyleFile: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/breezerc"
    readonly property url systemStyleFile: "file:///etc/xdg/breezerc"
    // Not: QSettings INI'de [General] kök gruptur; category "General" ise "[%General]" arar.
    // Bu yüzden category boş bırakılır.

    // sync() sonrası değerlerin yeniden okunması için
    property int _revision: 0

    // Önizleme: kaydedilmemiş değerler (anahtar adları dosyadakiyle aynı); dosyalardan önce okunur.
    // Boşken davranış değişmez.
    property var overrides: ({})

    function hasOverride(key) {
        const map = root.overrides;
        return map !== undefined && map !== null && typeof map === "object"
            && map[key] !== undefined && map[key] !== null && String(map[key]).trim() !== "";
    }

    function overrideBool(key) {
        if (!root.hasOverride(key)) {
            return undefined;
        }
        return root.parseBool({ value: function () { return root.overrides[key]; } }, key);
    }

    function overrideString(key) {
        if (!root.hasOverride(key)) {
            return undefined;
        }
        return root.parseString({ value: function () { return root.overrides[key]; } }, key);
    }

    function parseBool(settings, key) {
        if (!settings) {
            return undefined;
        }
        const raw = settings.value(key, "");
        if (raw === undefined || raw === null) {
            return undefined;
        }
        const text = String(raw).trim().toLowerCase();
        if (text === "") {
            return undefined;
        }
        if (text === "true" || text === "1" || text === "yes" || text === "on") {
            return true;
        }
        if (text === "false" || text === "0" || text === "no" || text === "off") {
            return false;
        }
        return undefined;
    }

    function readBoolRaw(key) {
        root._revision;
        const forced = root.overrideBool(key);
        if (forced !== undefined) {
            return forced;
        }
        const user = root.parseBool(userSettingsLoader.item, key);
        if (user !== undefined) {
            return user;
        }
        return root.parseBool(systemSettings, key);
    }

    function readBool(key) {
        const value = root.readBoolRaw(key);
        return value !== undefined ? value : true;
    }

    function parseString(settings, key) {
        if (!settings) {
            return undefined;
        }
        const raw = settings.value(key, "");
        if (raw === undefined || raw === null) {
            return undefined;
        }
        const text = String(raw).trim();
        return text === "" ? undefined : text;
    }

    function readString(key) {
        root._revision;
        const forced = root.overrideString(key);
        if (forced !== undefined) {
            return forced;
        }
        const user = root.parseString(userSettingsLoader.item, key);
        if (user !== undefined) {
            return user;
        }
        const system = root.parseString(systemSettings, key);
        return system !== undefined ? system : "";
    }

    function parseStringList(settings, key) {
        if (!settings) {
            return undefined;
        }
        const raw = settings.value(key, "");
        if (raw === undefined || raw === null) {
            return undefined;
        }
        let values = [];
        if (Array.isArray(raw) || (typeof raw === "object" && typeof raw.length === "number")) {
            // QSettings virgüllü değeri QStringList olarak verir (JS dizisi değil, dizi benzeri)
            for (let i = 0; i < raw.length; ++i) {
                values.push(raw[i]);
            }
        } else if (typeof raw === "string") {
            if (raw.trim() === "") {
                return undefined;
            }
            values = raw.split(",");
        } else {
            values = [String(raw)];
        }
        const result = [];
        for (let i = 0; i < values.length; ++i) {
            const item = String(values[i]).trim();
            if (item !== "" && result.indexOf(item) === -1) {
                result.push(item);
            }
        }
        return result;
    }

    function readStringList(key) {
        root._revision;
        if (root.hasOverride(key)) {
            const forced = root.parseStringList({ value: function () { return root.overrides[key]; } }, key);
            if (forced !== undefined) {
                return forced;
            }
        }
        const user = root.parseStringList(userSettingsLoader.item, key);
        if (user !== undefined) {
            return user;
        }
        const system = root.parseStringList(systemSettings, key);
        return system !== undefined ? system : [];
    }

    function parseIntRaw(settings, key) {
        if (!settings) {
            return undefined;
        }
        const raw = settings.value(key, "");
        if (raw === undefined || raw === null) {
            return undefined;
        }
        const text = String(raw).trim();
        if (text === "") {
            return undefined;
        }
        const value = Number(text);
        if (!isFinite(value)) {
            return undefined;
        }
        return Math.round(value);
    }

    function readStyleInt(key, fallback) {
        root._revision;
        if (root.hasOverride(key)) {
            const forced = root.parseIntRaw({ value: function () { return root.overrides[key]; } }, key);
            if (forced !== undefined) {
                return forced;
            }
        }
        const user = root.parseIntRaw(userStyleSettingsLoader.item, key);
        if (user !== undefined) {
            return user;
        }
        const system = root.parseIntRaw(systemStyleSettings, key);
        return system !== undefined ? system : fallback;
    }

    // Ro menü saydamlığı (breezerc [Style] MenuOpacity): 30..100, yoksa 75
    readonly property int menuOpacity: {
        const value = readStyleInt("MenuOpacity", 75);
        return Math.max(30, Math.min(100, value));
    }

    readonly property bool showNetwork: readBool("ShowNetwork")
    readonly property bool showVolume: {
        const value = readBoolRaw("ShowVolume");
        return value !== undefined ? value : true;
    }
    readonly property bool showQuickSettings: {
        const value = readBoolRaw("ShowQuickSettings");
        return value !== undefined ? value : showVolume;
    }
    readonly property bool showBluetooth: readBool("ShowBluetooth")
    // Pil yüzdesi yazısı; varsayılan gizli
    readonly property bool showBatteryPercentage: {
        const value = readBoolRaw("ShowBatteryPercentage");
        return value !== undefined ? value : false;
    }
    readonly property bool showNotifications: readBool("ShowNotifications")
    readonly property string notificationContent: {
        const value = readString("NotificationContent").toLowerCase();
        return (value === "hidden" || value === "summary" || value === "full") ? value : "hidden";
    }
    readonly property string notificationPosition: {
        return readString("NotificationPosition").toLowerCase() === "left" ? "left" : "right";
    }
    readonly property string statusPosition: {
        const value = readString("StatusPosition").toLowerCase();
        if (value === "top-left" || value === "top-right" || value === "bottom-left" || value === "clock") {
            return value;
        }
        return "bottom-right";
    }
    // Hızlı ayar paneli cam saydamlığı: QuickSettingsOpacity 20..100 (varsayılan 30); "menu" Ro menü saydamlığını izler
    readonly property int quickSettingsOpacity: {
        const raw = readString("QuickSettingsOpacity").trim().toLowerCase();
        if (raw === "menu") {
            return root.menuOpacity;
        }
        const value = parseInt(raw, 10);
        return isNaN(value) ? 30 : Math.max(20, Math.min(100, value));
    }
    // Pil simgesi yönü: vertical (varsayılan) ya da horizontal
    readonly property string batteryStyle: {
        return readString("BatteryStyle").toLowerCase() === "horizontal" ? "horizontal" : "vertical";
    }
    readonly property string quickSettingsSliders: {
        return readString("QuickSettingsSliders").toLowerCase() === "top" ? "top" : "bottom";
    }
    // Kilit ekranında Wi-Fi/Bluetooth/uçak modu döşemelerinin değiştirilebilirliği (varsayılan kapalı)
    readonly property bool quickSettingsNetworkToggles: {
        const value = readBoolRaw("QuickSettingsNetworkToggles");
        return value !== undefined ? value : false;
    }
    readonly property var quickSettings: {
        const defaults = ["wifi", "bluetooth", "airplane", "dnd", "brightness"];
        const source = readStringList("QuickSettings");
        const result = [];
        for (let i = 0; i < source.length; ++i) {
            const parts = String(source[i]).split(",");
            for (let j = 0; j < parts.length; ++j) {
                const key = String(parts[j]).trim().toLowerCase();
                if (key !== "" && result.indexOf(key) === -1) {
                    result.push(key);
                }
            }
        }
        return result.length > 0 ? result : defaults;
    }
    readonly property var notificationApps: readStringList("NotificationApps")
    readonly property var notificationBlockedApps: readStringList("NotificationBlockedApps")

    Loader {
        id: userSettingsLoader
        active: root.userFile.toString() !== ""
        // Kullanıcı dosyası ayrı yüklenir; yüklenince değerleri yeniden oku
        onLoaded: root._revision++
        sourceComponent: Settings {
            location: root.userFile
            category: ""
        }
    }

    Settings {
        id: systemSettings
        location: root.systemFile
        category: ""
    }

    Loader {
        id: userStyleSettingsLoader
        active: root.userFile.toString() !== ""
        onLoaded: root._revision++
        sourceComponent: Settings {
            location: root.userStyleFile
            category: "Style"
        }
    }

    Settings {
        id: systemStyleSettings
        location: root.systemStyleFile
        category: "Style"
    }

    // Bağlamalar Settings hazır olmadan değerlendirilir; hazır olunca yeniden oku
    Component.onCompleted: root._revision++
}
