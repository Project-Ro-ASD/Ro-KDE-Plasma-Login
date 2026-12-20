// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Ro güç düğmesi: basınca solunda etiketli yuvarlak düğmeler açılır (uyku, yeniden başlat,
// kapat, kullanıcı); güç düğmesi kapatma düğmesine döner. Esc, × ya da dışarı tıklamak kapatır.
Item {
    id: root

    property real diameter: 48
    property real iconSize: 22
    // Girdiler: { icon, text, visible, action }; { separator: true } bu görünümde yok sayılır
    property var entries: []
    readonly property bool opened: _stripOpen

    implicitWidth: powerButton.implicitWidth
    implicitHeight: powerButton.implicitHeight

    function isEntryVisible(entry) {
        return !!entry && !entry.separator && entry.visible !== false;
    }

    property bool _stripOpen: false
    // Klavyeyle açıldıysa ilk düğmede odak halkası görünür, fareyle açıldıysa görünmez
    property bool _openedByKeyboard: false

    function open(byKeyboard) {
        root._openedByKeyboard = byKeyboard === true;
        for (let i = 0; i < root.entries.length; i++) {
            if (isEntryVisible(root.entries[i])) {
                if (root._stripOpen) {
                    return;
                }
                root._stripOpen = true;
                closeAnim.stop();
                openAnim.restart();
                root._focusFirstVisible();
                return;
            }
        }
    }

    function _focusFirstVisible() {
        for (let i = 0; i < buttons.count; i++) {
            const b = buttons.itemAt(i);
            if (b && b.visible) {
                b.forceActiveFocus(root._openedByKeyboard ? Qt.TabFocusReason : Qt.PopupFocusReason);
                return;
            }
        }
    }

    function close() {
        if (!root._stripOpen) {
            return;
        }
        root._stripOpen = false;
        openAnim.stop();
        closeAnim.restart();
        powerButton.forceActiveFocus(Qt.PopupFocusReason);
    }

    // Girdide confirm varsa ({ now, countdown(n) }) Plasma'nın kapatma ekranı gibi 30 saniyelik
    // geri sayımlı onay açılır; süre dolunca ya da "Şimdi …" basılınca eylem çalışır.
    property var _pending: null
    property int _remaining: 0

    function trigger(entry) {
        root.close();
        if (!entry) {
            return;
        }
        if (entry.confirm) {
            root._pending = entry;
            root._remaining = 30;
            confirmDialog.open();
            return;
        }
        if (typeof entry.action === "function") {
            entry.action();
        }
    }

    function _confirmNow() {
        const entry = root._pending;
        confirmDialog.close();
        if (entry && typeof entry.action === "function") {
            entry.action();
        }
    }

    // Dışarı tıklayınca şeridi kapat (kök öğe ekran boyutundaki üst öğenin tümünü kaplar)
    MouseArea {
        id: outsideCatcher
        z: -1
        visible: root._stripOpen
        enabled: root._stripOpen
        x: -root.x
        y: -root.y
        width: root.parent ? root.parent.width : 0
        height: root.parent ? root.parent.height : 0
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            mouse.accepted = false;
            root.close();
        }
    }

    RoRoundButton {
        id: powerButton
        anchors.fill: parent
        showLabel: false
        diameter: root.diameter
        iconSize: root.iconSize
        icon.name: root.opened ? "window-close" : "system-shutdown"
        text: root.opened ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Cancel") : i18nd("plasma_login", "Shut Down")
        onClicked: root.opened ? root.close() : root.open()
        Keys.onReturnPressed: root.open(true)
        Keys.onEnterPressed: root.open(true)
        Keys.onSpacePressed: root.open(true)
        Keys.onEscapePressed: event => {
            if (root.opened) {
                root.close();
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }
    }

    // Popup yerine doğrudan güç düğmesinin soluna çıpalı şerit: genişlik ne zaman değişirse
    // değişsin sağ kenarı her zaman düğmenin solunda kalır.
    Item {
        id: strip
        anchors.right: powerButton.left
        anchors.rightMargin: 14
        anchors.top: powerButton.top
        width: row.width
        height: row.height
        visible: root._stripOpen || closeAnim.running
        opacity: 0

        Keys.onEscapePressed: event => {
            root.close();
            event.accepted = true;
        }

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: strip; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            NumberAnimation { target: slide; property: "x"; from: 24; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
        }
        NumberAnimation {
            id: closeAnim
            target: strip
            property: "opacity"
            to: 0
            duration: Kirigami.Units.shortDuration
        }

        Row {
            id: row
            spacing: 4
            transform: Translate { id: slide }

            Repeater {
                id: buttons
                model: root.entries
                delegate: RoRoundButton {
                    required property var modelData
                    visible: root.isEntryVisible(modelData)
                    showLabel: true
                    // Etiket uzunluğu ne olursa olsun düğmeler eşit aralıklı
                    width: Math.max(implicitWidth, root.diameter * 1.9)
                    diameter: root.diameter
                    iconSize: root.iconSize
                    icon.name: modelData && modelData.icon ? modelData.icon : ""
                    text: modelData && modelData.text ? modelData.text : ""
                    onClicked: root.trigger(modelData)
                    Keys.onReturnPressed: root.trigger(modelData)
                    Keys.onEnterPressed: root.trigger(modelData)
                    Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
                    Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
                }
            }
        }
    }

    QQC2.Popup {
        id: confirmDialog
        parent: QQC2.Overlay.overlay
        x: 0
        y: 0
        width: parent ? parent.width : 0
        height: parent ? parent.height : 0
        modal: true
        focus: true
        popupType: QQC2.Popup.Item
        closePolicy: QQC2.Popup.CloseOnEscape
        padding: 0
        QQC2.Overlay.modal: Item {}
        background: Rectangle {
            color: Qt.rgba(0, 0, 0, 0.85)
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Kirigami.Units.shortDuration }
        }

        onOpened: confirmButton.forceActiveFocus(Qt.PopupFocusReason)
        onClosed: {
            root._pending = null;
            powerButton.forceActiveFocus(Qt.PopupFocusReason);
        }

        Timer {
            interval: 1000
            repeat: true
            running: confirmDialog.opened
            onTriggered: {
                root._remaining -= 1;
                if (root._remaining <= 0) {
                    root._confirmNow();
                }
            }
        }

        contentItem: Item {
            Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
            Kirigami.Theme.inherit: false

            Column {
                anchors.centerIn: parent
                spacing: 28

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 48

                    RoRoundButton {
                        id: confirmButton
                        filled: true
                        showLabel: true
                        diameter: 88
                        iconSize: 36
                        icon.name: root._pending && root._pending.icon ? root._pending.icon : ""
                        text: root._pending && root._pending.confirm ? root._pending.confirm.now : ""
                        onClicked: root._confirmNow()
                        Keys.onReturnPressed: root._confirmNow()
                        Keys.onEnterPressed: root._confirmNow()
                        Keys.onRightPressed: cancelButton.forceActiveFocus(Qt.TabFocusReason)
                    }

                    RoRoundButton {
                        id: cancelButton
                        showLabel: true
                        diameter: 88
                        iconSize: 36
                        icon.name: "window-close"
                        text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Cancel")
                        onClicked: confirmDialog.close()
                        Keys.onReturnPressed: confirmDialog.close()
                        Keys.onEnterPressed: confirmDialog.close()
                        Keys.onLeftPressed: confirmButton.forceActiveFocus(Qt.BacktabFocusReason)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root._pending && root._pending.confirm ? root._pending.confirm.countdown(root._remaining) : ""
                    color: Kirigami.Theme.textColor
                    font.family: "Inter"
                    font.pixelSize: 16
                }
            }
        }
    }
}
