// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Ro güç menüsü: tek yuvarlak düğmeden açılan cam menü (uyku, yeniden başlat, kapat, kullanıcı).
Item {
    id: root
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    property real diameter: 48
    property real iconSize: 22
    // Giriş listesi: { icon, text, visible, action } veya { separator: true }
    property var entries: []
    readonly property bool opened: menu.opened

    implicitWidth: powerButton.implicitWidth
    implicitHeight: powerButton.implicitHeight

    function open() {
        if (!hasVisibleEntries()) {
            return;
        }
        menu.open();
    }

    function close() {
        menu.close();
    }

    function toggle() {
        if (menu.opened) {
            menu.close();
        } else {
            open();
        }
    }

    function isEntryVisible(entry) {
        return !!entry && !entry.separator && entry.visible !== false;
    }

    function hasVisibleEntries() {
        for (let i = 0; i < root.entries.length; i++) {
            if (isEntryVisible(root.entries[i])) {
                return true;
            }
        }
        return false;
    }

    function isSeparatorVisible(idx) {
        const entry = root.entries[idx];
        if (!entry || !entry.separator) {
            return false;
        }
        let hasBefore = false;
        for (let i = idx - 1; i >= 0; i--) {
            if (root.entries[i] && root.entries[i].separator) {
                break;
            }
            if (isEntryVisible(root.entries[i])) {
                hasBefore = true;
                break;
            }
        }
        if (!hasBefore) {
            return false;
        }
        for (let i = idx + 1; i < root.entries.length; i++) {
            if (isEntryVisible(root.entries[i])) {
                return true;
            }
        }
        return false;
    }

    function firstVisibleIndex() {
        for (let i = 0; i < root.entries.length; i++) {
            if (isEntryVisible(root.entries[i])) {
                return i;
            }
        }
        return -1;
    }

    function moveFocus(step) {
        const count = root.entries.length;
        if (count === 0) {
            return;
        }
        let idx = menu.activeIndex < 0 ? (step > 0 ? -1 : 0) : menu.activeIndex;
        for (let i = 0; i < count; i++) {
            idx = (idx + step + count) % count;
            if (isEntryVisible(root.entries[idx])) {
                menu.activeIndex = idx;
                return;
            }
        }
    }

    function triggerEntry(idx) {
        if (idx < 0 || idx >= root.entries.length) {
            return;
        }
        const entry = root.entries[idx];
        if (!isEntryVisible(entry)) {
            return;
        }
        menu.close();
        if (typeof entry.action === "function") {
            entry.action();
        }
    }

    RoRoundButton {
        id: powerButton
        anchors.fill: parent
        showLabel: false
        diameter: root.diameter
        iconSize: root.iconSize
        icon.name: "system-shutdown"
        text: "Power"
        Accessible.name: "Power"
        onClicked: root.toggle()
        Keys.onReturnPressed: root.open()
        Keys.onEnterPressed: root.open()
    }

    QQC2.Popup {
        id: menu
        parent: powerButton
        x: Math.round(powerButton.width - width)
        y: -height - 8
        padding: 6
        modal: false
        focus: true
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutsideParent
        implicitWidth: Math.max(180, menuContent.implicitWidth + leftPadding + rightPadding)
        implicitHeight: menuContent.implicitHeight + topPadding + bottomPadding

        property int activeIndex: -1

        onOpened: {
            activeIndex = root.firstVisibleIndex();
            menuContent.forceActiveFocus();
        }
        onClosed: {
            activeIndex = -1;
            powerButton.forceActiveFocus(Qt.PopupFocusReason);
        }

        background: Rectangle {
            radius: 12
            color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 0.62)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.12)
        }

        contentItem: Column {
            id: menuContent
            spacing: 2
            focus: true

            Keys.onUpPressed: root.moveFocus(-1)
            Keys.onDownPressed: root.moveFocus(1)
            Keys.onReturnPressed: root.triggerEntry(menu.activeIndex)
            Keys.onEnterPressed: root.triggerEntry(menu.activeIndex)
            Keys.onSpacePressed: root.triggerEntry(menu.activeIndex)
            Keys.onEscapePressed: menu.close()

            Repeater {
                model: root.entries
                delegate: Item {
                    id: itemDelegate
                    required property int index
                    required property var modelData

                    readonly property bool isSep: !!modelData && !!modelData.separator
                    readonly property bool shown: isSep
                        ? root.isSeparatorVisible(index)
                        : root.isEntryVisible(modelData)

                    visible: shown
                    implicitWidth: isSep ? 1 : (entryRow.implicitWidth + 24)
                    implicitHeight: shown ? (isSep ? 9 : 36) : 0
                    width: menuContent.width

                    Rectangle {
                        visible: itemDelegate.isSep
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        height: 1
                        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.14)
                    }

                    Rectangle {
                        id: entryBg
                        visible: !itemDelegate.isSep
                        anchors.fill: parent
                        radius: 8
                        color: menu.activeIndex === itemDelegate.index
                            ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.35)
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Row {
                            id: entryRow
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            spacing: 10

                            Kirigami.Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                source: (!itemDelegate.isSep && itemDelegate.modelData && itemDelegate.modelData.icon) ? itemDelegate.modelData.icon : ""
                                color: root.ink
                                isMask: true
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (!itemDelegate.isSep && itemDelegate.modelData && itemDelegate.modelData.text) ? itemDelegate.modelData.text : ""
                                color: root.ink
                                font.family: "Inter"
                                font.pixelSize: 14
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: menu.activeIndex = itemDelegate.index
                            onClicked: root.triggerEntry(itemDelegate.index)
                        }
                    }
                }
            }
        }
    }
}
