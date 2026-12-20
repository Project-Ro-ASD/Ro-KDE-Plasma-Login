// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Örnek düzeyli hap pil (RoBattery görünümü); gerçek pil verisi okunmaz.
Item {
    id: root
    property bool vertical: true
    property real level: 76
    property color accent: "#7da2e8"

    implicitWidth: vertical ? 13 : 30
    implicitHeight: vertical ? 30 : 13
    width: implicitWidth
    height: implicitHeight

    Item {
        width: 30
        height: 13
        anchors.centerIn: parent
        rotation: root.vertical ? -90 : 0

        Rectangle {
            width: 26
            height: 13
            radius: 4
            color: "transparent"
            border.width: 1.5
            border.color: "#FFFFFF"

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 3
                width: Math.max(0, 20 * root.level / 100)
                radius: 2
                color: root.accent
            }
        }
        Rectangle {
            x: 27.5
            y: 4
            width: 2.5
            height: 5
            radius: 1
            color: "#FFFFFF"
        }
    }
}
