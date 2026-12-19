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

    // sync() sonrası değerlerin yeniden okunması için
    property int _revision: 0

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

    function readBool(key) {
        root._revision;
        const user = root.parseBool(userSettingsLoader.item, key);
        if (user !== undefined) {
            return user;
        }
        const system = root.parseBool(systemSettings, key);
        return system !== undefined ? system : true;
    }

    readonly property bool showNetwork: readBool("ShowNetwork")
    readonly property bool showVolume: readBool("ShowVolume")

    Loader {
        id: userSettingsLoader
        active: root.userFile.toString() !== ""
        sourceComponent: Settings {
            location: root.userFile
            category: "General"
        }
    }

    Settings {
        id: systemSettings
        location: root.systemFile
        category: "General"
    }

    // Bağlamalar Settings hazır olmadan değerlendirilir; hazır olunca yeniden oku
    Component.onCompleted: root._revision++
}
