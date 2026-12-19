// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.kirigami as Kirigami
import QtQuick.Layouts

// Ro saati: gölgesiz, Inter; saat 24 saat biçiminde (PAN-09).
ColumnLayout {
    id: root
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    property real timeSize: 96
    property int align: Qt.AlignHCenter
    property date now: new Date()

    spacing: 4

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Text {
        Layout.alignment: root.align
        text: Qt.formatTime(root.now, "HH:mm")
        color: root.ink
        font.family: "Inter"
        font.weight: Font.Light
        font.pixelSize: root.timeSize
        font.features: { "tnum": 1 }
    }
    Text {
        Layout.alignment: root.align
        text: root.now.toLocaleDateString(Qt.locale(), "d MMMM yyyy, dddd")
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
        font.family: "Inter"
        font.pixelSize: Math.round(root.timeSize * 0.22)
    }
}
