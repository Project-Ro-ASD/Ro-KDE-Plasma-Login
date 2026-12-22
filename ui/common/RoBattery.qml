// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.battery

// Ro hap biçimli pil göstergesi: çerçeve yazı renginde, dolgu vurgu (düşükte kırmızı).
RowLayout {
    id: root

    property real fontSize: Kirigami.Theme.defaultFont.pointSize
    // Dikey (varsayılan) ya da yatay hap
    property bool vertical: true
    // Yüzde yazısı simgenin solunda olsun mu
    property bool labelFirst: false
    // Yüzde yazısı (BatteryPercentage); varsayılan gizli
    property bool showLabel: true
    // Hap boyutu çarpanı (1 = 30x13 px)
    property real pillScale: 1
    property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    BatteryControlModel {
        id: batteryControl
    }

    readonly property int percent: Math.max(0, Math.min(100, batteryControl.percent))
    readonly property bool charging: batteryControl.pluggedIn
    readonly property bool low: !charging && percent < 20
    readonly property color fillColor: low ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.highlightColor

    spacing: Kirigami.Units.smallSpacing
    // Dahili pil var mı (masaüstünde yok)
    readonly property bool available: batteryControl.hasInternalBatteries
    visible: available
    layoutDirection: root.labelFirst ? Qt.RightToLeft : Qt.LeftToRight

    Item {
        id: pill
        Layout.preferredWidth: Math.round((root.vertical ? 13 : 30) * root.pillScale)
        Layout.preferredHeight: Math.round((root.vertical ? 30 : 13) * root.pillScale)
        Layout.alignment: Qt.AlignVCenter

        // Yatay çizilen hap dikeyde ortasından -90° döndürülür (uç yukarı bakar)
        Item {
        id: shape
        width: 30
        height: 13
        anchors.centerIn: parent
        rotation: root.vertical ? -90 : 0
        scale: root.pillScale

        // Pil gövdesi (26x13, 1.5 px çizgi)
        Rectangle {
            id: body
            x: 0
            y: 0
            width: 26
            height: 13
            radius: 4
            color: "transparent"
            border.width: 1.5
            border.color: root.ink

            // Dolgu çubuğu
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 3
                width: Math.max(0, (body.width - 6) * (root.percent / 100))
                radius: 2
                color: root.fillColor
                Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            // Şarj simgesi (şimşek): simge temasına bağlı kalmadan çizilir
            Canvas {
                id: bolt
                visible: root.charging
                anchors.centerIn: parent
                // Şimşek dikeyde de dik dursun
                rotation: root.vertical ? 90 : 0
                width: 9
                height: 11

                onVisibleChanged: if (visible) requestPaint()
                Connections {
                    target: root
                    function onInkChanged() { bolt.requestPaint(); }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.beginPath();
                    ctx.moveTo(5.6, 0.5);
                    ctx.lineTo(1.2, 6.0);
                    ctx.lineTo(4.4, 6.0);
                    ctx.lineTo(3.4, 10.5);
                    ctx.lineTo(7.8, 4.8);
                    ctx.lineTo(4.6, 4.8);
                    ctx.closePath();
                    ctx.fillStyle = root.ink;
                    ctx.fill();
                    ctx.lineWidth = 0.8;
                    ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.45);
                    ctx.stroke();
                }
            }
        }

        // Sağdaki küçük uç (kutup)
        Rectangle {
            x: body.width + 1.5
            anchors.verticalCenter: body.verticalCenter
            width: 2.5
            height: 5
            radius: 1.25
            color: root.ink
        }
        }
    }

    PlasmaComponents3.Label {
        id: batteryLabel
        visible: root.showLabel
        font.pointSize: root.fontSize
        text: i18ndc("plasma_applet_org.kde.plasma.battery", "Placeholder is battery percentage", "%1%", root.percent)
        textFormat: Text.PlainText
        color: root.ink
        Accessible.name: i18nd("plasma_applet_org.kde.plasma.battery", "Battery at %1%", root.percent)
        Layout.alignment: Qt.AlignVCenter
    }
}
