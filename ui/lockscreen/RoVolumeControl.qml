// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.volume

import "../common" as Ro

// Kilit ekranı ses denetimi: varsayılan çıkışın ses simgesi, açılır panelde kaydırıcı ve sessize alma.
Item {
    id: root

    property url userFile: ""
    property real diameter: 40
    property real iconSize: 20

    SinkModel { id: sinkModel }

    Ro.RoOptions {
        id: options
        userFile: root.userFile
    }

    readonly property var sink: PreferredDevice.sink ? PreferredDevice.sink : null
    readonly property bool hasSink: sink !== null && sink !== undefined
    readonly property bool muted: hasSink ? sink.muted === true : false
    readonly property real level: hasSink
        ? Math.max(0, Math.min(1, sink.volume / PulseAudio.NormalVolume))
        : 0
    readonly property string volumeIcon: {
        if (!hasSink || muted) {
            return "audio-volume-muted-symbolic";
        }
        if (level < 0.33) {
            return "audio-volume-low-symbolic";
        }
        return level < 0.66 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic";
    }

    function setLevel(value) {
        if (!hasSink) {
            return;
        }
        sink.volume = Math.round(PulseAudio.NormalVolume * Math.max(0, Math.min(1, value)));
    }

    function toggleMuted() {
        if (!hasSink) {
            return;
        }
        sink.muted = !muted;
    }

    visible: options.showVolume && hasSink
    onVisibleChanged: {
        if (!visible) {
            popup.close();
        }
    }

    implicitWidth: diameter
    implicitHeight: diameter

    Ro.RoRoundButton {
        id: button
        anchors.centerIn: parent
        diameter: root.diameter
        iconSize: root.iconSize
        icon.name: root.volumeIcon
        text: i18nd("plasma_applet_org.kde.plasma.volume", "Volume")
        onClicked: popup.opened ? popup.close() : popup.open()
    }

    QQC2.Popup {
        id: popup
        parent: button
        // Item türü: ayrı pencere açılmaz, kilit yüzeyinin içinde kalır
        popupType: QQC2.Popup.Item
        width: 280
        x: Math.round(button.width - width)
        y: button.height + 8
        padding: 12
        modal: false
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

        background: Rectangle {
            radius: 12
            color: Qt.rgba(0, 0, 0, 0.78)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)
        }

        contentItem: ColumnLayout {
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                PlasmaComponents3.ToolButton {
                    checkable: true
                    checked: root.muted
                    icon.name: root.volumeIcon
                    onClicked: {
                        if (root.hasSink) {
                            root.sink.muted = checked;
                        }
                    }
                }

                PlasmaComponents3.Slider {
                    id: slider
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    stepSize: 1
                    value: Math.round(root.level * 100)
                    onMoved: root.setLevel(value / 100)
                }

                Text {
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(root.level * 100) + "%"
                    color: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 13
                }
            }
        }
    }
}
