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
    readonly property bool opened: strip.opened

    implicitWidth: powerButton.implicitWidth
    implicitHeight: powerButton.implicitHeight

    function isEntryVisible(entry) {
        return !!entry && !entry.separator && entry.visible !== false;
    }

    // Klavyeyle açıldıysa ilk düğmede odak halkası görünür, fareyle açıldıysa görünmez
    property bool _openedByKeyboard: false

    function open(byKeyboard) {
        root._openedByKeyboard = byKeyboard === true;
        for (let i = 0; i < root.entries.length; i++) {
            if (isEntryVisible(root.entries[i])) {
                strip.open();
                return;
            }
        }
    }

    function close() {
        strip.close();
    }

    function trigger(entry) {
        strip.close();
        if (entry && typeof entry.action === "function") {
            entry.action();
        }
    }

    RoRoundButton {
        id: powerButton
        anchors.fill: parent
        showLabel: false
        diameter: root.diameter
        iconSize: root.iconSize
        icon.name: strip.opened ? "window-close" : "system-shutdown"
        text: strip.opened ? i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Cancel") : i18nd("plasma_login", "Shut Down")
        onClicked: strip.opened ? strip.close() : root.open()
        Keys.onReturnPressed: root.open(true)
        Keys.onEnterPressed: root.open(true)
        Keys.onSpacePressed: root.open(true)
    }

    QQC2.Popup {
        id: strip
        parent: powerButton
        // Şeridin sağ kenarı güç düğmesinin solunda, düğmelerin üst kenarı onunla aynı hizada
        x: -width - spacingToButton
        y: 0
        readonly property real spacingToButton: 14
        padding: 0
        modal: false
        // Ayrı pencere değil, sahnenin içinde: kilit ekranında ve giriş ekranında konum aynı kalsın
        popupType: QQC2.Popup.Item
        focus: true
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutsideParent
        background: null

        // Açılışta yalnız içerik kayar; x'e animasyon yazılırsa genişlik henüz hesaplanmadan konum
        // sabitleniyor, şerit sağa taşıp güç düğmesinin üstüne itiliyordu.
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
                NumberAnimation { target: slide; property: "x"; from: 24; to: 0; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Kirigami.Units.shortDuration }
        }

        onOpened: {
            for (let i = 0; i < buttons.count; i++) {
                const b = buttons.itemAt(i);
                if (b && b.visible) {
                    b.forceActiveFocus(root._openedByKeyboard ? Qt.TabFocusReason : Qt.PopupFocusReason);
                    return;
                }
            }
        }
        onClosed: powerButton.forceActiveFocus(Qt.PopupFocusReason)

        contentItem: Row {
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
}
