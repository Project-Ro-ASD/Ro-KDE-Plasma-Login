// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Ro giriş ekranının küçültülmüş, etkileşimsiz önizlemesi (Sistem Ayarları için).
// Sistem verisi okumaz, kimlik doğrulaması yapmaz; yalnız verilen değerlerle çizer.
// Tasarım boyutu 1280x800'dür; çağıran Item'ı ölçekler.
Item {
    id: root

    property bool card: false
    property bool followAccent: true
    property bool tintWallpaper: false
    // Kullanıcının vurgu rengi; followAccent kapalıysa Ro varsayılan mavisi kullanılır
    property color accent: "#7da2e8"
    property url wallpaper: ""
    property string userName: "Ro"

    readonly property color effectiveAccent: followAccent ? accent : "#7da2e8"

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

    // Vurgu tonu: duvar kâğıdının üstüne yarı saydam renk
    Rectangle {
        anchors.fill: parent
        visible: root.tintWallpaper
        color: Qt.rgba(root.effectiveAccent.r, root.effectiveAccent.g, root.effectiveAccent.b, 0.30)
    }

    // Cam kartta yazıların okunması için hafif karartma
    Rectangle {
        anchors.fill: parent
        visible: root.card
        color: Qt.rgba(0, 0, 0, 0.28)
    }

    Column {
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
        accent: root.effectiveAccent
        userName: root.userName
    }

    // Sağ altta güç menüsü düğmesi
    PreviewRound {
        anchors.right: parent.right
        anchors.rightMargin: 32
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        iconName: "system-shutdown"
    }
}
