// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

// Ro yuvarlak düğme: cam (güç düğmeleri) ya da vurgu dolgulu (giriş oku). İsteğe bağlı alt etiket.
T.AbstractButton {
    id: control
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    property bool filled: false
    property bool showLabel: false
    property real diameter: 48
    property real iconSize: 22

    readonly property color fill: filled
        ? Kirigami.Theme.highlightColor
        : Qt.rgba(control.ink.r, control.ink.g, control.ink.b, 0.10 + (hovered ? 0.08 : 0) + (down ? 0.06 : 0))
    readonly property color fg: filled
        ? (Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.highlightColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF")
        : control.ink

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    implicitWidth: Math.max(diameter, showLabel ? labelItem.implicitWidth : 0)
    implicitHeight: diameter + (showLabel ? labelItem.implicitHeight + 8 : 0)
    Accessible.name: text

    contentItem: Item {
        Rectangle {
            id: circle
            width: control.diameter
            height: control.diameter
            radius: width / 2
            anchors.horizontalCenter: parent.horizontalCenter
            color: control.fill
            border.width: control.visualFocus ? 2 : (control.filled ? 0 : 1)
            border.color: control.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(control.ink.r, control.ink.g, control.ink.b, 0.22)
            Behavior on color { ColorAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: control.iconSize
                height: control.iconSize
                source: control.icon.name
                color: control.fg
                isMask: true
            }
        }
        Text {
            id: labelItem
            visible: control.showLabel
            anchors.top: circle.bottom
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            text: control.text
            color: Qt.rgba(control.ink.r, control.ink.g, control.ink.b, 0.9)
            font.family: "Inter"
            font.pixelSize: 13
        }
    }

    T.ToolTip.visible: !showLabel && hovered && text.length > 0
    T.ToolTip.text: text
    T.ToolTip.delay: 400
}
