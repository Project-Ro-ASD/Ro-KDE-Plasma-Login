// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.bluezqt as BluezQt

// Bluetooth durumu: yalnızca açıkken gösterilir; bağlı cihaz varsa adı/sayısı, kapalıysa ya da adaptör yoksa gizli.
RowLayout {
    id: root

    property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
    property real textSize: 15
    property url userFile: ""

    readonly property bool available: BluezQt.Manager.adapters.length > 0
    readonly property bool enabled: BluezQt.Manager.bluetoothOperational
    readonly property var connectedDevices: BluezQt.Manager.connectedDevices
    readonly property int connectedCount: connectedDevices ? connectedDevices.length : 0
    readonly property string connectedName: {
        if (root.connectedCount <= 0) {
            return "";
        }
        if (root.connectedCount > 1) {
            return i18ndp("plasma_applet_org.kde.plasma.bluetooth", "%1 device", "%1 devices", root.connectedCount);
        }
        const device = root.connectedDevices[0];
        if (!device) {
            return "";
        }
        return String(device.friendlyName || device.name || device.remoteName || "");
    }
    // Kilit ekranı durum satırıyla aynı simge; bağlı cihaz yoksa da soluklaştırılmaz
    readonly property string iconName: "network-bluetooth-activated-symbolic"

    RoOptions {
        id: options
        userFile: root.userFile
    }

    visible: options.showBluetooth && root.available && root.enabled
    spacing: Math.round(root.textSize * 0.4)

    Kirigami.Icon {
        Layout.preferredWidth: Math.round(root.textSize * 1.35)
        Layout.preferredHeight: Math.round(root.textSize * 1.35)
        source: root.iconName
        fallback: "network-bluetooth-symbolic"
        color: root.ink
        isMask: true
    }

    Text {
        visible: root.enabled && root.connectedCount > 0 && root.connectedName !== ""
        text: root.connectedName
        color: root.ink
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: root.textSize
        elide: Text.ElideRight
        maximumLineCount: 1
    }
}
