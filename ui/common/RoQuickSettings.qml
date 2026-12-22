// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Templates as T
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.volume
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin

// Ortak durum satırı ve hızlı ayarlar açılır paneli.
Item {
    id: root

    property url userFile: ""
    property Item wallpaperItem: null
    property string translationDomain: "kscreenlocker_greet"
    property bool dndSupported: true
    property bool brightnessSupported: true
    property bool networkTogglesAllowed: true
    // Durum satırının en sağında Ro pili
    property bool showBattery: true
    property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
    property real textSize: 15
    property real iconSize: 20
    property bool openUpward: options.statusPosition === "bottom-right" || options.statusPosition === "bottom-left"

    SinkModel { id: sinkModel }
    ScreenBrightnessControl { id: screenBrightnessControl }

    PlasmaNM.EnabledConnections { id: enabledConnections }
    PlasmaNM.AvailableDevices { id: availableDevices }
    PlasmaNM.Handler { id: handler }

    Loader {
        id: dndLoader
        active: root.dndSupported
        sourceComponent: Item {
            property double tick: Date.now()
            property alias settings: notificationSettings

            NotificationManager.Settings { id: notificationSettings }

            Timer {
                interval: 30000
                running: {
                    tick;
                    const until = notificationSettings.notificationsInhibitedUntil;
                    return Boolean(until) && !isNaN(until.getTime()) && Date.now() < until.getTime();
                }
                repeat: true
                onTriggered: tick = Date.now()
            }
        }
    }

    RoOptions {
        id: options
        userFile: root.userFile
    }

    // Ağ durumunu yeniden kullan (model ve zamanlayıcı RoNetworkStatus içinde)
    RoNetworkStatus {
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
    readonly property bool showBrightness: root.brightnessSupported
        && brightnessAvailable
        && options.quickSettings.indexOf("brightness") !== -1

    function setBrightnessLevel(value) {
        if (!root.brightnessSupported || !brightnessAvailable) {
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

    // Kilit sürecinde NotificationManager.Server.valid false'tur; bu yüzden ona bağlanmaz.
    readonly property bool dndEnabled: {
        if (!root.dndSupported || !dndLoader.item) {
            return false;
        }
        dndLoader.item.tick;
        const ns = dndLoader.item.settings;
        let inhibited = false;
        const until = ns.notificationsInhibitedUntil;
        if (until && !isNaN(until.getTime())) {
            inhibited = inhibited || (Date.now() < until.getTime());
        }
        inhibited = inhibited || ns.notificationsInhibitedByApplication;
        if (ns.inhibitNotificationsWhenFullscreen) {
            inhibited = inhibited || ns.fullscreenFocused;
        }
        if (ns.inhibitNotificationsWhenScreensMirrored) {
            inhibited = inhibited || ns.screensMirrored;
        }
        return inhibited;
    }

    function setDndEnabled(enable) {
        if (!root.dndSupported || !dndLoader.item) {
            return;
        }
        const ns = dndLoader.item.settings;
        if (enable) {
            const d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            ns.notificationsInhibitedUntil = d;
            ns.save();
        } else {
            ns.notificationsInhibitedUntil = undefined;
            ns.revokeApplicationInhibitions();
            ns.fullscreenFocused = false;
            ns.screensMirrored = false;
            ns.save();
        }
    }

    // --- Döşemeler ---

    readonly property var tileKeys: {
        const requested = options.quickSettings;
        const available = {
            dnd: root.dndSupported,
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

    function isNetworkTile(key) {
        return key === "wifi" || key === "bluetooth" || key === "airplane";
    }

    function isTileLocked(key) {
        return isNetworkTile(key) && (!root.networkTogglesAllowed || !options.quickSettingsNetworkToggles);
    }

    function toggle(key) {
        if (root.isTileLocked(key)) {
            return;
        }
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
        Accessible.name: i18nd(root.translationDomain, "Quick settings")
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

            // 1. Ağ: Wi-Fi'de simge + SSID, kabloluda yalnız simge, bağlantı yoksa soluk çevrimdışı simgesi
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

            // 2. Bluetooth: adaptör açıksa yalnız simge (cihaz adı yok)
            Kirigami.Icon {
                visible: !root.airplaneEnabled && options.showBluetooth && root.bluetoothAvailable && root.bluetoothEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "network-bluetooth-activated-symbolic"
                fallback: "network-bluetooth-symbolic"
                color: root.ink
                isMask: true
            }

            // 3. Uçak modu: açıkken bağlantı simgelerinin yerine en solda görünür
            Kirigami.Icon {
                visible: root.airplaneEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "network-flightmode-on-symbolic"
                color: root.ink
                isMask: true
            }

            // 4. Rahatsız etme: yalnız açıkken
            Kirigami.Icon {
                visible: root.dndSupported && root.dndEnabled
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignVCenter
                source: "notifications-disabled-symbolic"
                color: root.ink
                isMask: true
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

            // 6. Pil: en sağda, simgelerle aynı boyda
            RoBattery {
                id: statusBattery
                visible: root.showBattery && available
                Layout.alignment: Qt.AlignVCenter
                vertical: options.batteryStyle === "vertical"
                labelFirst: true
                showLabel: options.showBatteryPercentage
                pillScale: root.iconSize / 30
                ink: root.ink
            }
        }
    }

    // Ses ve parlaklık kaydırıcıları (ayara göre üstte veya altta gösterilir)
    Component {
        id: slidersComponent

        ColumnLayout {
            spacing: 10

            RowLayout {
                visible: root.hasSink && options.showVolume
                Layout.fillWidth: true
                spacing: 8

                PlasmaComponents3.ToolButton {
                    checkable: true
                    checked: root.muted
                    icon.name: root.volumeIcon
                    Accessible.name: i18ndc("plasma_applet_org.kde.plasma.volume", "@action:button", "Mute")
                    onClicked: {
                        if (root.hasSink) {
                            root.sink.muted = checked;
                        }
                    }
                }

                PlasmaComponents3.Slider {
                    id: slider
                    Accessible.name: i18nd("plasma_applet_org.kde.plasma.volume", "Audio Volume")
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
                    Accessible.name: i18ndc("plasma_applet_org.kde.plasma.brightness", "Display brightness", "Brightness")
                }

                PlasmaComponents3.Slider {
                    id: brightnessSlider
                    Accessible.name: i18ndc("plasma_applet_org.kde.plasma.brightness", "Display brightness", "Brightness")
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
        }
    }

    QQC2.Popup {
        id: popup
        parent: button
        // Item türü: ayrı pencere açılmaz, kilit yüzeyinin içinde kalır
        popupType: QQC2.Popup.Item
        width: 356
        x: root.popupX()
        y: root.popupY()
        padding: 0
        modal: false
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

        readonly property real scaleOriginX: {
            const pos = options.statusPosition;
            if (pos === "bottom-right" || pos === "top-right") {
                return width;
            }
            if (pos === "bottom-left" || pos === "top-left") {
                return 0;
            }
            return width / 2;
        }
        readonly property real scaleOriginY: root.openUpward ? height : 0
        readonly property bool slidersAtTop: options.quickSettingsSliders === "top"
        readonly property bool hasSliders: (root.hasSink && options.showVolume) || root.showBrightness

        // Konum (x/y) canlandırılmaz; opaklık, içerik kayması ve ölçek canlandırılır
        enter: Transition {
            ParallelAnimation {
                NumberAnimation {
                    target: popup
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupBgSlide
                    property: "y"
                    from: root.openUpward ? 12 : -12
                    to: 0
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupSlide
                    property: "y"
                    from: root.openUpward ? 12 : -12
                    to: 0
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupBgScale
                    property: "xScale"
                    from: 0.96
                    to: 1
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupBgScale
                    property: "yScale"
                    from: 0.96
                    to: 1
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupScale
                    property: "xScale"
                    from: 0.96
                    to: 1
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: popupScale
                    property: "yScale"
                    from: 0.96
                    to: 1
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.OutCubic
                }
            }
        }

        exit: Transition {
            NumberAnimation {
                target: popup
                property: "opacity"
                from: 1
                to: 0
                duration: Kirigami.Units.shortDuration
            }
        }

        background: Item {
            id: popupBg

            readonly property bool hasWallpaper: root.wallpaperItem !== null
                && root.wallpaperItem !== undefined
                && root.wallpaperItem.width > 0
                && root.wallpaperItem.height > 0
            readonly property int cornerRadius: 12
            readonly property real tintAlpha: options.quickSettingsOpacity / 100
            readonly property bool useBlur: popup.visible && hasWallpaper && tintAlpha < 1

            transform: [
                Scale {
                    id: popupBgScale
                    origin.x: popup.scaleOriginX
                    origin.y: popup.scaleOriginY
                },
                Translate {
                    id: popupBgSlide
                }
            ]

            // Yuvarlatılmış köşe maskesi (MultiEffect için)
            Rectangle {
                id: popupBgMask
                anchors.fill: parent
                radius: popupBg.cornerRadius
                visible: false
                layer.enabled: popupBg.useBlur
            }

            // Duvar kağıdını bulanıklaştır; yoksa ya da opaksa yüklenmez
            Loader {
                anchors.fill: parent
                active: popupBg.useBlur

                sourceComponent: Item {
                    anchors.fill: parent

                    ShaderEffectSource {
                        id: blurSource
                        anchors.fill: parent
                        sourceItem: root.wallpaperItem
                        live: true
                        hideSource: false
                        visible: false
                        sourceRect: {
                            // Animasyon ve konum değişikliklerinde yeniden hesaplamak için bağımlılıklar
                            popup.x;
                            popup.y;
                            popup.width;
                            popup.height;
                            popupBg.width;
                            popupBg.height;
                            popupBgSlide.x;
                            popupBgSlide.y;
                            popupBgScale.xScale;
                            popupBgScale.yScale;
                            root.x;
                            root.y;
                            const wp = root.wallpaperItem;
                            if (!wp) {
                                return Qt.rect(0, 0, 0, 0);
                            }
                            wp.x;
                            wp.y;
                            wp.width;
                            wp.height;
                            const mapped = popupBg.mapToItem(wp, 0, 0, popupBg.width, popupBg.height);
                            return Qt.rect(mapped.x, mapped.y, mapped.width, mapped.height);
                        }
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: blurSource
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 64
                        maskEnabled: true
                        maskSource: popupBgMask
                    }
                }
            }

            // Koyu cam katmanı ve çerçeve (MenuOpacity=100 iken opak)
            Rectangle {
                anchors.fill: parent
                radius: popupBg.cornerRadius
                color: Qt.rgba(0, 0, 0, popupBg.tintAlpha)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)
            }
        }

        contentItem: Item {
            implicitWidth: popupColumn.implicitWidth + 24
            implicitHeight: popupColumn.implicitHeight + 24

            transform: [
                Scale {
                    id: popupScale
                    origin.x: popup.scaleOriginX
                    origin.y: popup.scaleOriginY
                },
                Translate {
                    id: popupSlide
                }
            ]

            ColumnLayout {
                id: popupColumn
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                Loader {
                    active: popup.slidersAtTop
                    visible: active && popup.hasSliders
                    Layout.fillWidth: true
                    sourceComponent: slidersComponent
                }

                // İki sütunlu denetim merkezi tarzı hap döşemeler
                GridLayout {
                    visible: tileRepeater.count > 0
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        id: tileRepeater
                        model: root.tileKeys

                        delegate: T.AbstractButton {
                            id: tile
                            required property var modelData
                            property string tileKey: String(modelData)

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
                                case "dnd": return i18nd(root.translationDomain, "Do Not Disturb");
                                case "wifi": return i18nd(root.translationDomain, "Wi-Fi");
                                case "bluetooth": return i18nd(root.translationDomain, "Bluetooth");
                                case "airplane": return i18nd(root.translationDomain, "Airplane mode");
                                }
                                return "";
                            }
                            readonly property string statusText: {
                                switch (tile.tileKey) {
                                case "dnd":
                                    return root.dndEnabled
                                        ? i18nd(root.translationDomain, "On")
                                        : i18nd(root.translationDomain, "Off");
                                case "wifi":
                                    if (!root.wifiEnabled) {
                                        return i18nd(root.translationDomain, "Off");
                                    }
                                    if (networkStatus.wirelessConnected && networkStatus.connectionName !== "") {
                                        return networkStatus.connectionName;
                                    }
                                    return i18nd(root.translationDomain, "On");
                                case "bluetooth":
                                    if (!root.bluetoothEnabled) {
                                        return i18nd(root.translationDomain, "Off");
                                    }
                                    const devices = BluezQt.Manager.connectedDevices;
                                    const count = devices ? devices.length : 0;
                                    if (count > 1) {
                                        return i18ndp("plasma_applet_org.kde.plasma.bluetooth", "%1 device", "%1 devices", count);
                                    }
                                    if (count === 1 && devices[0]) {
                                        const name = String(devices[0].friendlyName || devices[0].name || devices[0].remoteName || "");
                                        if (name !== "") {
                                            return name;
                                        }
                                    }
                                    return i18nd(root.translationDomain, "On");
                                case "airplane":
                                    return root.airplaneEnabled
                                        ? i18nd(root.translationDomain, "On")
                                        : i18nd(root.translationDomain, "Off");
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
                            readonly property color fg: tile.active
                                ? Kirigami.Theme.highlightedTextColor
                                : "#FFFFFF"
                            readonly property bool locked: root.isTileLocked(tile.tileKey)

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 52
                            hoverEnabled: !tile.locked
                            focusPolicy: tile.locked ? Qt.NoFocus : Qt.TabFocus
                            Accessible.name: tile.label
                            Accessible.description: tile.locked ? i18nd(root.translationDomain, "Locked") : ""
                            onClicked: {
                                if (!tile.locked) {
                                    root.toggle(tile.tileKey);
                                }
                            }

                            background: Rectangle {
                                radius: 12
                                color: tile.active
                                    ? Kirigami.Theme.highlightColor
                                    : Qt.rgba(1, 1, 1, 0.10)
                                border.width: tile.visualFocus ? 2 : (tile.active ? 0 : 1)
                                border.color: tile.visualFocus
                                    ? Kirigami.Theme.highlightColor
                                    : Qt.rgba(1, 1, 1, 0.16)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: Qt.rgba(1, 1, 1, tile.locked ? 0 : (tile.down ? 0.14 : (tile.hovered ? 0.08 : 0)))
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                }

                                Kirigami.Icon {
                                    visible: tile.locked
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 6
                                    width: 12
                                    height: 12
                                    source: "object-locked"
                                    isMask: true
                                    color: tile.fg
                                    opacity: 0.75
                                }
                            }

                            contentItem: RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Kirigami.Icon {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    Layout.alignment: Qt.AlignVCenter
                                    source: tile.iconName
                                    isMask: true
                                    color: tile.fg
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        text: tile.label
                                        color: tile.fg
                                        font.family: "Inter"
                                        font.weight: Font.DemiBold
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }

                                    Text {
                                        visible: tile.statusText !== ""
                                        Layout.fillWidth: true
                                        text: tile.statusText
                                        color: tile.fg
                                        opacity: tile.active ? 0.85 : 0.65
                                        font.family: "Inter"
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }
                                }
                            }
                        }
                    }
                }

                Loader {
                    active: !popup.slidersAtTop
                    visible: active && popup.hasSliders
                    Layout.fillWidth: true
                    sourceComponent: slidersComponent
                }
            }
        }
    }
}
