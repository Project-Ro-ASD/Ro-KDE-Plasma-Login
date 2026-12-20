// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.kirigami as Kirigami

// Önizleme yuvarlak düğmesi (RoRoundButton görünümü): cam ya da vurgu dolgulu. Etkileşimsizdir.
Rectangle {
    id: root
    property bool filled: false
    property color accent: "#7da2e8"
    property string iconName: ""
    property real iconSize: 22

    width: 48
    height: 48
    radius: width / 2
    color: filled ? accent : Qt.rgba(1, 1, 1, 0.10)
    border.width: filled ? 0 : 1
    border.color: Qt.rgba(1, 1, 1, 0.22)

    Kirigami.Icon {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: root.iconName
        isMask: true
        color: root.filled
            ? (Kirigami.ColorUtils.brightnessForColor(root.accent) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF")
            : "#FFFFFF"
    }
}
