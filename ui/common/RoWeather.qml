// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.kirigami as Kirigami

// Kilit ekranında anlık hava durumu. Kilit ekranı ağa çıkamadığı için veriyi Ro hava durumu
// bileşeni (ro-widgets/ro-weather) ~/.config/ro-weather-lockscreenrc [Now] grubuna yazar.
// Bileşen yoksa, ayarı kapalıysa ya da veri 3 saatten eskiyse hiçbir şey gösterilmez.
RowLayout {
    id: root

    property color ink: "#FFFFFF"
    property real textSize: 21
    property int maxAgeSeconds: 3 * 60 * 60

    property url file: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/ro-weather-lockscreenrc"
    // sync() sonrası değerlerin yeniden okunması için
    property int _revision: 0

    function read(key) {
        root._revision;
        return String(settings.value(key, ""));
    }

    readonly property string temperature: read("temperature")
    readonly property string iconName: read("icon")
    readonly property string place: read("place")
    readonly property bool fresh: {
        root._revision;
        const updated = Number(read("updated"));
        return updated > 0 && Date.now() / 1000 - updated < root.maxAgeSeconds;
    }

    visible: read("show") === "true" && temperature !== "" && fresh
    spacing: Math.round(textSize * 0.4)

    Settings {
        id: settings
        location: root.file
        category: "Now"
    }
    // Bağlamalar Settings hazır olmadan değerlendirilir; hazır olunca yeniden oku
    Component.onCompleted: root._revision++

    // Uzun süre kilitli kalırsa bileşenin yazdığı yeni değerleri al
    Timer {
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        onTriggered: {
            settings.sync();
            root._revision++;
        }
    }

    Kirigami.Icon {
        Layout.preferredWidth: Math.round(root.textSize * 1.5)
        Layout.preferredHeight: Math.round(root.textSize * 1.5)
        source: root.iconName !== "" ? root.iconName : "weather-none-available"
    }
    Text {
        text: root.temperature
        color: root.ink
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: root.textSize
    }
    Text {
        visible: root.place !== ""
        text: root.place
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
        font.family: "Inter"
        font.pixelSize: root.textSize
    }
}
