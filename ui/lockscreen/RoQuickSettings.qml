// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.volume
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin

import "../common" as Ro

// Kilit ekranı durum satırı ve hızlı ayarlar açılır paneli.
Item {
    id: root

    property url userFile: ""
    property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
    property real textSize: 15
    property real iconSize: 20
    property bool openUpward: options.statusPosition === "bottom-right" || options.statusPosition === "bottom-left"

    SinkModel { id: sinkModel }
    ScreenBrightnessControl { id: screenBrightnessControl }

    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.AvailableDevices { id: availableDevices }
    PlasmaNM.Handler { id: handler }
    NotificationManager.Settings { id: notificationSettings }

    Ro.RoOptions {
        id: options
        userFile: root.userFile
    }

    // Ağ durumunu yeniden kullan (model ve zamanlayıcı RoNetworkStatus içinde)
    Ro.RoNetworkStatus {
        id: networkStatus
        visible: false
        userFile: root.userFile
    }

    // --- Ses ---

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

    // --- Parlaklık ---

    // QAbstractListModel'in QML'de bağlanabilir özelliği yok; KDE'nin Connections kalıbıyla okunur.
    property var _displaysInfo: []

    function _refreshDisplays() {
        const displays = screenBrightnessControl.displays;
        const roleIds = ["displayName", "isInternal", "brightness", "maxBrightness", "label"]
            .map(name => displays.KItemModels.KRoleNames.role(name));
        _displaysInfo = [...Array(displays.rowCount()).keys()].map(i => {
            const modelIndex = displays.index(i, 0);
            return {
                displayName: displays.data(modelIndex, roleIds[0]),
                isInternal: displays.data(modelIndex, roleIds[1]),
                brightness: displays.data(modelIndex, roleIds[2]),
                maxBrightness: displays.data(modelIndex, roleIds[3]),
                label: displays.data(modelIndex, roleIds[4])
            };
        });
    }

    Connections {
        target: screenBrightnessControl.displays
        function onDataChanged() { root._refreshDisplays(); }
        function onModelReset() { root._refreshDisplays(); }
        function onRowsInserted() { root._refreshDisplays(); }
        function onRowsMoved() { root._refreshDisplays(); }
        function onRowsRemoved() { root._refreshDisplays(); }
    }

    readonly property bool brightnessAvailable: screenBrightnessControl.isBrightnessAvailable

    // Ana ekran: dahili panel varsa o, yoksa ilk ekran.
    readonly property var _mainDisplay: {
        for (var i = 0; i < _displaysInfo.length; i++) {
            if (_displaysInfo[i].isInternal) {
                return _displaysInfo[i];
            }
        }
        return _displaysInfo.length > 0 ? _displaysInfo[0] : null;
    }

    readonly property real brightnessLevel: {
        const display = _mainDisplay;
        return (display && display.maxBrightness > 0)
            ? Math.max(0, Math.min(1, display.brightness / display.maxBrightness))
            : 0;
    }
    readonly property string brightnessIcon: brightnessLevel < 0.5
        ? "brightness-low-symbolic"
        : "brightness-high-symbolic"
    readonly property bool showBrightness: brightnessAvailable
        && options.quickSettings.indexOf("brightness") !== -1

    function setBrightnessLevel(value) {
        if (!brightnessAvailable) {
            return;
        }
        const display = _mainDisplay;
        if (!display || display.maxBrightness <= 0) {
            return;
        }
        // Kilit ekranını karartmamak için en düşük değer %5.
        const clamped = Math.max(0.05, Math.min(1, value));
        // OSD gereksiz: değişiklik arayüzde görünüyor (KDE'nin isSilent bayrağı).
        screenBrightnessControl.isSilent = true;
        screenBrightnessControl.setBrightness(display.displayName,
            Math.round(display.maxBrightness * clamped));
    }

    // --- Wi-Fi ---

    readonly property bool wifiAvailable: availableDevices.wirelessDeviceAvailable
    readonly property bool wifiEnabled: enabledConnections.wirelessEnabled

    function setWifiEnabled(enable) {
        handler.enableWireless(enable);
    }

    // --- Bluetooth ---

    readonly property bool bluetoothAvailable: BluezQt.Manager.adapters.length > 0
    readonly property bool bluetoothEnabled: BluezQt.Manager.bluetoothOperational

    function setBluetoothEnabled(enable) {
        BluezQt.Manager.bluetoothBlocked = !enable;
        BluezQt.Manager.adapters.forEach(adapter => {
            adapter.powered = enable;
        });
    }

    // --- Uçak modu ---

    readonly property bool airplaneEnabled: PlasmaNM.Configuration.airplaneModeEnabled

    function setAirplaneEnabled(enable) {
        handler.enableAirplaneMode(enable);
        PlasmaNM.Configuration.airplaneModeEnabled = enable;
    }

    // --- Rahatsız etme ---

    property double _dndTick: Date.now()
    Timer {
        interval: 30000
        running: {
            root._dndTick;
            const until = notificationSettings.notificationsInhibitedUntil;
            return Boolean(until) && !isNaN(until.getTime()) && Date.now() < until.getTime();
        }
        repeat: true
        onTriggered: root._dndTick = Date.now()
    }

    // Kilit sürecinde NotificationManager.Server.valid false'tur; bu yüzden ona bağlanmaz.
    readonly property bool dndEnabled: {
        root._dndTick;
        let inhibited = false;
        const until = notificationSettings.notificationsInhibitedUntil;
        if (until && !isNaN(until.getTime())) {
            inhibited = inhibited || (Date.now() < until.getTime());
        }
        inhibited = inhibited || notificationSettings.notificationsInhibitedByApplication;
        if (notificationSettings.inhibitNotificationsWhenFullscreen) {
            inhibited = inhibited || notificationSettings.fullscreenFocused;
        }
        if (notificationSettings.inhibitNotificationsWhenScreensMirrored) {
            inhibited = inhibited || notificationSettings.screensMirrored;
        }
        return inhibited;
    }

    function setDndEnabled(enable) {
        if (enable) {
            const d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            notificationSettings.notificationsInhibitedUntil = d;
            notificationSettings.save();
        } else {
            notificationSettings.notificationsInhibitedUntil = undefined;
            notificationSettings.revokeApplicationInhibitions();
            notificationSettings.fullscreenFocused = false;
            notificationSettings.screensMirrored = false;
            notificationSettings.save();
        }
    }

    // --- Döşemeler ---

    readonly property var tileKeys: {
        const requested = options.quickSettings;
        const available = {
            dnd: true,
            wifi: root.wifiAvailable,
            bluetooth: root.bluetoothAvailable,
            airplane: true
        };
        const result = [];
        for (let i = 0; i < requested.length; ++i) {
            const key = String(requested[i]).trim().toLowerCase();
            if (available[key] === true && result.indexOf(key) === -1) {
                result.push(key);
            }
        }
        return result;
    }

    function toggle(key) {
        if (key === "dnd") {
            root.setDndEnabled(!root.dndEnabled);
        } else if (key === "wifi") {
            root.setWifiEnabled(!root.wifiEnabled);
        } else if (key === "bluetooth") {
            root.setBluetoothEnabled(!root.bluetoothEnabled);
        } else if (key === "airplane") {
            root.setAirplaneEnabled(!root.airplaneEnabled);
        }
    }

    // Açılır panel ekranın dışına taşmasın; sağ konumlarda sağa, sol konumlarda sola hizalansın.
    function popupX() {
        const margin = 8;
        const point = button.mapToItem(null, 0, 0);
        const winWidth = button.Window.width > 0 ? button.Window.width : 300 + margin * 2;
        const popupWidth = popup.width > 0 ? popup.width : 300;
        const pos = options.statusPosition;
        let desired;
        if (pos === "bottom-right" || pos === "top-right") {
            desired = point.x + button.width - popupWidth;
        } else if (pos === "bottom-left" || pos === "top-left") {
            desired = point.x;
        } else {
            desired = point.x + (button.width - popupWidth) / 2;
        }
        const clamped = Math.max(margin, Math.min(winWidth - popupWidth - margin, desired));
        return Math.round(clamped - point.x);
    }

    function popupY() {
        const margin = 8;
        const point = button.mapToItem(null, 0, 0);
        const winHeight = button.Window.height > 0 ? button.Window.height : 0;
        const popupHeight = popup.implicitHeight > 0 ? popup.implicitHeight : popup.height;
        let desired = root.openUpward
            ? point.y - popupHeight - 8
            : point.y + button.height + 8;
        if (winHeight > 0 && popupHeight > 0) {
            desired = Math.max(margin, Math.min(winHeight - popupHeight - margin, desired));
        }
        return Math.round(desired - point.y);
    }

    Component.onCompleted: root._refreshDisplays()

    Connections {
        target: options
        function onShowQuickSettingsChanged() {
            if (!options.showQuickSettings) {
                popup.close();
            }
        }
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    T.AbstractButton {
        id: button
        // Templates düğmesi boyutunu içerikten kendisi almaz
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: implicitContentHeight + topPadding + bottomPadding
        hoverEnabled: options.showQuickSettings
        focusPolicy: options.showQuickSettings ? Qt.TabFocus : Qt.NoFocus
        leftPadding: 12
        rightPadding: 12
        topPadding: 8
        bottomPadding: 8
        Accessible.name: i18nd("kscreenlocker_greet", "Quick settings")
        onClicked: {
            if (!options.showQuickSettings) {
                return;
            }
            popup.opened ? popup.close() : popup.open();
        }

        background: Rectangle {
            radius: 14
            color: !options.showQuickSettings
                ? "transparent"
                : button.down
                    ? Qt.rgba(1, 1, 1, 0.16)
                    : button.hovered
                        ? Qt.rgba(1, 1, 1, 0.10)
                        : "transparent"
            border.width: button.visualFocus ? 2 : 0
            border.color: button.visualFocus ? Kirigami.Theme.highlightColor : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        contentItem: RowLayout {
            spacing: 10

            // 1. Rahatsız etme: yalnız açıkken
            Kirigami.Icon {
                visible: root.dndEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "notifications-disabled-symbolic"
                color: root.ink
                isMask: true
            }

            // 2. Uçak modu: açıkken bağlantı simgelerinin yerine yalnız bu görünür
            Kirigami.Icon {
                visible: root.airplaneEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "network-flightmode-on-symbolic"
                color: root.ink
                isMask: true
            }

            // 3. Bluetooth: adaptör açıksa yalnız simge (cihaz adı yok)
            Kirigami.Icon {
                visible: !root.airplaneEnabled && options.showBluetooth && root.bluetoothAvailable && root.bluetoothEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "bluetooth-active-symbolic"
                color: root.ink
                isMask: true
            }

            // 4. Ağ: Wi-Fi'de simge + SSID, kabloluda yalnız simge, bağlantı yoksa soluk çevrimdışı simgesi
            RowLayout {
                visible: !root.airplaneEnabled && options.showNetwork
                Layout.alignment: Qt.AlignVCenter
                spacing: Math.round(root.textSize * 0.4)

                Kirigami.Icon {
                    Layout.preferredWidth: root.iconSize
                    Layout.preferredHeight: root.iconSize
                    Layout.alignment: Qt.AlignVCenter
                    source: networkStatus.iconName
                    color: networkStatus.connected
                        ? root.ink
                        : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.55)
                    isMask: true
                }

                Text {
                    visible: networkStatus.wirelessConnected && networkStatus.connectionName !== ""
                    text: networkStatus.connectionName
                    color: root.ink
                    font.family: "Inter"
                    font.weight: Font.DemiBold
                    font.pixelSize: root.textSize
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // 5. Ses: her zaman görünür
            Kirigami.Icon {
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: root.volumeIcon
                color: root.ink
                isMask: true
            }
        }
    }

    QQC2.Popup {
        id: popup
        parent: button
        // Item türü: ayrı pencere açılmaz, kilit yüzeyinin içinde kalır
        popupType: QQC2.Popup.Item
        width: 300
        x: root.popupX()
        y: root.popupY()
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
            spacing: 12

            RowLayout {
                visible: root.hasSink && options.showVolume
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

            RowLayout {
                visible: root.showBrightness
                Layout.fillWidth: true
                spacing: 8

                PlasmaComponents3.ToolButton {
                    icon.name: root.brightnessIcon
                }

                PlasmaComponents3.Slider {
                    id: brightnessSlider
                    Layout.fillWidth: true
                    from: 5
                    to: 100
                    stepSize: 1
                    value: Math.max(5, Math.round(root.brightnessLevel * 100))
                    onMoved: root.setBrightnessLevel(value / 100)
                }

                Text {
                    Layout.preferredWidth: 36
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(root.brightnessLevel * 100) + "%"
                    color: "#FFFFFF"
                    font.family: "Inter"
                    font.pixelSize: 13
                }
            }

            GridLayout {
                visible: tileRepeater.count > 0
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                columns: 2
                columnSpacing: 24
                rowSpacing: 14

                Repeater {
                    id: tileRepeater
                    model: root.tileKeys

                    delegate: Ro.RoRoundButton {
                        id: tile
                        property string tileKey: modelData

                        readonly property bool active: {
                            switch (tile.tileKey) {
                            case "dnd": return root.dndEnabled;
                            case "wifi": return root.wifiEnabled;
                            case "bluetooth": return root.bluetoothEnabled;
                            case "airplane": return root.airplaneEnabled;
                            }
                            return false;
                        }
                        readonly property string label: {
                            switch (tile.tileKey) {
                            case "dnd": return i18nd("kscreenlocker_greet", "Do Not Disturb");
                            case "wifi": return i18nd("kscreenlocker_greet", "Wi-Fi");
                            case "bluetooth": return i18nd("kscreenlocker_greet", "Bluetooth");
                            case "airplane": return i18nd("kscreenlocker_greet", "Airplane mode");
                            }
                            return "";
                        }
                        readonly property string iconName: {
                            switch (tile.tileKey) {
                            case "dnd": return tile.active
                                ? "notifications-disabled-symbolic"
                                : "preferences-desktop-notification-symbolic";
                            case "wifi": return tile.active
                                ? "network-wireless-symbolic"
                                : "network-wireless-disabled-symbolic";
                            case "bluetooth": return tile.active
                                ? "network-bluetooth-activated-symbolic"
                                : "bluetooth-disabled-symbolic";
                            case "airplane": return tile.active
                                ? "network-flightmode-on-symbolic"
                                : "network-flightmode-off-symbolic";
                            }
                            return "";
                        }

                        Layout.alignment: Qt.AlignHCenter
                        showLabel: true
                        diameter: 44
                        iconSize: 20
                        filled: tile.active
                        icon.name: tile.iconName
                        text: tile.label
                        onClicked: root.toggle(tile.tileKey)
                    }
                }
            }
        }
    }
}
