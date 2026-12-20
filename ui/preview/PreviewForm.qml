// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Avatar, ad, parola kutusu ve ok düğmesi (MainBlock/RoLogin görünümü); isteğe bağlı cam kart. Etkileşimsizdir.
Item {
    id: root
    property bool card: false
    property color accent: "#7da2e8"
    property string userName: "Ro"
    property string placeholder: "Parola"

    readonly property string initial: userName.trim().length > 0 ? userName.trim().charAt(0).toLocaleUpperCase() : ""

    implicitWidth: 340 + (card ? 64 : 0)
    implicitHeight: form.implicitHeight + (card ? 56 : 0)
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: root.card ? Qt.rgba(0.12, 0.125, 0.13, 0.62) : "transparent"
        border.width: root.card ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.12)
    }

    ColumnLayout {
        id: form
        anchors.centerIn: parent
        width: 340
        spacing: 14

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 112
            Layout.preferredHeight: 112
            radius: 56
            color: root.accent
            Text {
                anchors.centerIn: parent
                text: root.initial
                color: "#0F1A33"
                font.family: "Inter"
                font.weight: Font.DemiBold
                font.pixelSize: 40
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.userName
            color: "#FFFFFF"
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: 22
        }

        Item { Layout.preferredHeight: 2 }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 12
                color: Qt.rgba(1, 1, 1, 0.10)
                border.width: 2
                border.color: root.accent
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    text: root.placeholder
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.family: "Inter"
                    font.pixelSize: 15
                }
            }

            PreviewRound {
                filled: true
                accent: root.accent
                width: 44
                height: 44
                iconSize: 20
                iconName: "go-next"
            }
        }
    }
}
