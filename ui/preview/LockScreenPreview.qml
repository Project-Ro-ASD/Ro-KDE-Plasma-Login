// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import "../common" as Ro

// Ro kilit ekranının küçültülmüş, etkileşimsiz önizlemesi (Sistem Ayarları için).
// Canlı sistem verisi okumaz, kimlik doğrulaması yapmaz; kaydedilmemiş ayarları `options` ile alır.
// Tasarım boyutu 1280x800'dür; çağıran Item'ı ölçekler.
Item {
    id: root

    // ro-plasma-loginrc anahtarları: Card, StatusPosition, NotificationPosition, NotificationContent,
    // ShowNotifications, ShowQuickSettings, QuickSettingsSliders, QuickSettingsOpacity, BatteryStyle ...
    property var options: ({})
    property url wallpaper: ""
    property color accent: "#7da2e8"
    property string userName: "Ro"

    readonly property bool card: {
        const value = root.options ? root.options.Card : undefined;
        if (value === undefined || value === null) {
            return false;
        }
        return value === true || ["true", "1", "yes", "on"].indexOf(String(value).trim().toLowerCase()) !== -1;
    }

    Ro.RoOptions {
        id: ro
        overrides: root.options ? root.options : ({})
    }

    readonly property string pos: ro.statusPosition
    readonly property bool statusAtBottom: pos === "bottom-right" || pos === "bottom-left"
    readonly property bool statusAtRight: pos === "bottom-right" || pos === "top-right"
    // Güç düğmesi sağ altta; alttaki sağ durum satırı onun soluna oturur
    readonly property real statusRightEdge: pos === "bottom-right" ? root.width - 32 - 48 - 16 : root.width - 32
    readonly property bool panelOpensUp: statusAtBottom
    readonly property bool slidersOnTop: ro.quickSettingsSliders === "top"

    implicitWidth: 1280
    implicitHeight: 800
    width: implicitWidth
    height: implicitHeight
    clip: true

    PreviewWallpaper {
        id: wall
        anchors.fill: parent
        source: root.wallpaper
    }

    // Saat ve tarih
    Column {
        id: clock
        y: Math.round(root.height * 0.12)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 4
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "09:41"
            color: "#FFFFFF"
            font.family: "Inter"
            font.weight: Font.Light
            font.pixelSize: 96
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "20 Aralık 2026, Pazar"
            color: Qt.rgba(1, 1, 1, 0.85)
            font.family: "Inter"
            font.pixelSize: 21
        }
    }

    PreviewForm {
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2 + 40)
        card: root.card
        accent: root.accent
        userName: root.userName
    }

    // Bildirim kartları
    Column {
        id: notes
        visible: ro.showNotifications
        anchors.verticalCenter: parent.verticalCenter
        x: ro.notificationPosition === "right" ? root.width - width - 32 : 32
        width: Math.min(340, Math.max(200, root.width * 0.28))
        spacing: 10

        Repeater {
            model: [
                { app: "Mesajlar", title: "Elif Yılmaz", body: "Akşam yemeğe geliyor musun? Saat sekizde buluşuyoruz." },
                { app: "Takvim", title: "Ekip toplantısı", body: "Yarın 10:00, görüşme odası. Gündem ektedir." }
            ]
            delegate: Rectangle {
                required property var modelData
                width: notes.width
                height: noteLayout.implicitHeight + 24
                radius: 16
                color: Qt.rgba(0, 0, 0, 0.55)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)

                Column {
                    id: noteLayout
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 3

                    Text {
                        width: parent.width
                        text: modelData.app
                        color: Qt.rgba(1, 1, 1, 0.7)
                        font.family: "Inter"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: ro.notificationContent === "hidden" ? "Yeni bildirim" : modelData.title
                        color: "#FFFFFF"
                        font.family: "Inter"
                        font.weight: Font.DemiBold
                        font.pixelSize: 14
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        visible: ro.notificationContent === "full"
                        text: modelData.body
                        color: Qt.rgba(1, 1, 1, 0.85)
                        font.family: "Inter"
                        font.pixelSize: 13
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // Durum satırı: ağ, ses ve pil
    Row {
        id: statusRow
        spacing: 14
        height: 40
        x: {
            if (root.pos === "clock") {
                return Math.round((root.width - width) / 2);
            }
            return root.statusAtRight ? root.statusRightEdge - width : 32;
        }
        y: {
            if (root.pos === "clock") {
                return Math.round(clock.y + clock.height + 10);
            }
            return root.statusAtBottom ? root.height - height - 32 : 32;
        }

        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20
            source: "network-wireless-symbolic"
            isMask: true
            color: "#FFFFFF"
        }
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20
            source: "audio-volume-high-symbolic"
            isMask: true
            color: "#FFFFFF"
        }
        PreviewBattery {
            anchors.verticalCenter: parent.verticalCenter
            vertical: ro.batteryStyle === "vertical"
            accent: root.accent
            level: 76
        }
    }

    // Güç düğmesi sağ altta
    PreviewRound {
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        iconName: "system-shutdown"
    }

    // Açık hızlı ayarlar paneli
    Item {
        id: panel
        visible: ro.showQuickSettings
        readonly property real cornerRadius: 18
        width: 340
        height: panelColumn.implicitHeight + 24
        x: {
            if (root.pos === "clock") {
                return Math.round((root.width - width) / 2);
            }
            return root.statusAtRight ? root.statusRightEdge - width : 32;
        }
        y: root.panelOpensUp ? statusRow.y - height - 10 : statusRow.y + statusRow.height + 10

        Rectangle {
            id: panelMask
            anchors.fill: parent
            radius: panel.cornerRadius
            visible: false
            layer.enabled: true
        }

        ShaderEffectSource {
            id: blurSource
            anchors.fill: parent
            sourceItem: wall
            sourceRect: Qt.rect(panel.x, panel.y, panel.width, panel.height)
            visible: false
            live: true
        }

        MultiEffect {
            anchors.fill: parent
            source: blurSource
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            maskEnabled: true
            maskSource: panelMask
        }

        Rectangle {
            anchors.fill: parent
            radius: panel.cornerRadius
            color: Qt.rgba(0, 0, 0, ro.quickSettingsOpacity / 100)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)
        }

        Column {
            id: panelColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 10
            Loader {
                active: root.slidersOnTop
                visible: active
                width: parent.width
                sourceComponent: slidersComponent
            }
            Grid {
                id: tiles
                width: parent.width
                columns: 2
                spacing: 8
                Repeater {
                    model: [
                        { label: "Wi-Fi", status: "Ro-Ag", icon: "network-wireless-symbolic", active: true },
                        { label: "Bluetooth", status: "Kapalı", icon: "bluetooth-symbolic", active: false },
                        { label: "Uçak modu", status: "Kapalı", icon: "airplane-mode-symbolic", active: false },
                        { label: "Rahatsız etme", status: "Kapalı", icon: "notifications-disabled-symbolic", active: false }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        width: (tiles.width - tiles.spacing) / 2
                        height: 52
                        radius: 12
                        color: modelData.active ? root.accent : Qt.rgba(1, 1, 1, 0.10)
                        border.width: modelData.active ? 0 : 1
                        border.color: Qt.rgba(1, 1, 1, 0.16)
                        readonly property color fg: modelData.active
                            ? (Kirigami.ColorUtils.brightnessForColor(root.accent) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF")
                            : "#FFFFFF"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            spacing: 8
                            Kirigami.Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20; height: 20
                                source: modelData.icon
                                isMask: true
                                color: parent.parent.fg
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: modelData.label
                                    color: parent.parent.parent.fg
                                    font.family: "Inter"
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 13
                                }
                                Text {
                                    text: modelData.status
                                    color: parent.parent.parent.fg
                                    opacity: 0.7
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }
            Loader {
                active: !root.slidersOnTop
                visible: active
                width: parent.width
                sourceComponent: slidersComponent
            }
        }

        // Sürgüler: ses ve parlaklık (örnek değerler)
        Component {
            id: slidersComponent
            Column {
            id: slidersItem
            width: parent ? parent.width : 0
            spacing: 10
            Repeater {
                model: [
                    { icon: "audio-volume-high-symbolic", value: 0.7 },
                    { icon: "brightness-high", value: 0.55 }
                ]
                delegate: Item {
                    required property var modelData
                    width: slidersItem.width
                    height: 28
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        source: modelData.icon
                        isMask: true
                        color: "#FFFFFF"
                    }
                    Rectangle {
                        x: 30
                        width: parent.width - 30
                        height: 6
                        radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.20)
                        Rectangle {
                            width: parent.width * modelData.value
                            height: parent.height
                            radius: 3
                            color: root.accent
                        }
                        Rectangle {
                            x: parent.width * modelData.value - 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16; radius: 8
                            color: "#FFFFFF"
                        }
                    }
                }
            }
            }
        }
    }
}
