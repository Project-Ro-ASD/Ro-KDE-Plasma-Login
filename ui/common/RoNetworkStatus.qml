// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.plasma.networkmanagement as PlasmaNM

// Geçerli ağ bağlantısının simgesi ve adı (Wi-Fi'de SSID). Ayarlardan kapatılabilir.
RowLayout {
    id: root

    property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
    property real textSize: 15
    property url userFile: ""

    // Model değişince türetilmiş değerler yeniden hesaplansın diye sayaç
    property int _networkRevision: 0

    PlasmaNM.NetworkStatus { id: networkStatus }
    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.NetworkModel { id: connectionModel }
    PlasmaNM.AppletProxyModel {
        id: appletProxyModel
        sourceModel: connectionModel
    }
    PlasmaNM.ConnectionIcon { id: connectionIcon }

    RoOptions {
        id: options
        userFile: root.userFile
    }

    // Tarama sırasında model sürekli değişir; değerleri değişimler durulunca bir kez hesapla
    Timer {
        id: networkRevisionTimer
        interval: 300
        onTriggered: root._networkRevision++
    }

    Connections {
        target: appletProxyModel
        function onDataChanged() { networkRevisionTimer.restart(); }
        function onModelReset() { networkRevisionTimer.restart(); }
        function onRowsInserted() { networkRevisionTimer.restart(); }
        function onRowsRemoved() { networkRevisionTimer.restart(); }
    }

    Connections {
        target: networkStatus
        function onActiveConnectionsChanged() { networkRevisionTimer.restart(); }
        function onConnectivityChanged() { networkRevisionTimer.restart(); }
    }

    function activeRow(type) {
        if (!appletProxyModel || typeof appletProxyModel.rowCount !== "function") {
            return null;
        }
        const count = appletProxyModel.rowCount();
        for (let i = 0; i < count; i++) {
            const index = appletProxyModel.index(i, 0);
            if (appletProxyModel.data(index, PlasmaNM.NetworkModel.ConnectionStateRole) !== PlasmaNM.Enums.Activated) {
                continue;
            }
            const rowType = appletProxyModel.data(index, PlasmaNM.NetworkModel.TypeRole);
            if (type !== undefined && rowType !== type) {
                continue;
            }
            return index;
        }
        return null;
    }

    readonly property bool wirelessConnected: {
        root._networkRevision;
        return enabledConnections.wirelessEnabled && root.activeRow(PlasmaNM.Enums.Wireless) !== null;
    }

    readonly property bool wiredConnected: {
        root._networkRevision;
        return root.activeRow(PlasmaNM.Enums.Wired) !== null;
    }

    readonly property bool connected: {
        root._networkRevision;
        return root.activeRow(PlasmaNM.Enums.Wireless) !== null
            || root.activeRow(PlasmaNM.Enums.Wired) !== null
            || root.activeRow() !== null;
    }

    readonly property string connectionName: {
        root._networkRevision;
        let index = root.activeRow(PlasmaNM.Enums.Wireless);
        if (index !== null) {
            const ssid = appletProxyModel.data(index, PlasmaNM.NetworkModel.SsidRole);
            if (ssid) {
                return String(ssid);
            }
        }
        index = root.activeRow();
        if (index !== null) {
            return String(appletProxyModel.data(index, PlasmaNM.NetworkModel.ItemUniqueNameRole)
                || appletProxyModel.data(index, PlasmaNM.NetworkModel.NameRole) || "");
        }
        return "";
    }

    readonly property int signalStrength: {
        root._networkRevision;
        const index = root.activeRow(PlasmaNM.Enums.Wireless);
        if (index === null) {
            return 0;
        }
        const strength = Number(appletProxyModel.data(index, PlasmaNM.NetworkModel.SignalRole));
        return isNaN(strength) ? 0 : Math.max(0, Math.min(100, strength));
    }

    readonly property string iconName: {
        root._networkRevision;
        if (!root.connected) {
            return "network-offline-symbolic";
        }
        if (root.wirelessConnected) {
            const strength = root.signalStrength;
            const level = strength >= 80 ? "excellent"
                : strength >= 60 ? "good"
                : strength >= 40 ? "ok"
                : strength >= 20 ? "weak"
                : "none";
            return "network-wireless-signal-" + level + "-symbolic";
        }
        if (root.wiredConnected) {
            return "network-wired-activated-symbolic";
        }
        return connectionIcon.connectionIcon || "network-offline-symbolic";
    }

    visible: options.showNetwork
    spacing: Math.round(root.textSize * 0.4)

    Kirigami.Icon {
        Layout.preferredWidth: Math.round(root.textSize * 1.35)
        Layout.preferredHeight: Math.round(root.textSize * 1.35)
        source: root.iconName
        color: root.ink
        isMask: true
    }

    Text {
        text: root.connected
            ? root.connectionName
            : i18ndc("plasmanetworkmanagement-libs", "description of unconnected network interface state", "Not connected")
        color: root.ink
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: root.textSize
        elide: Text.ElideRight
        maximumLineCount: 1
    }
}
