// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.ki18n
import org.kde.notificationmanager as NM

import "../common" as Ro

// Kilit ekranında gelen bildirimler. Yalnızca kilit ekranı açıldıktan sonra gelenleri görür.
Item {
    id: root

    property url userFile: ""
    property color ink: "#FFFFFF"
    property real maxListHeight: 0
    property double _timeTick: Date.now()
    property var _dismissed: ({})
    property var _seen: ({})
    property var cards: []

    implicitHeight: listView.height
    height: listView.height

    Ro.RoOptions {
        id: options
        userFile: root.userFile
    }

    readonly property string contentMode: options.notificationContent
    readonly property var allowedApps: options.notificationApps
    readonly property var blockedApps: options.notificationBlockedApps

    NM.WatchedNotificationsModel {
        id: watchedModel
    }

    function cleanBody(text) {
        return String(text || "")
            .replace(/^\s*<\?xml[^>]*\?>/, "")
            .replace(/^\s*<html>/, "")
            .replace(/<\/html>\s*$/, "")
            // Kilitliyken resim/bağlantı yüklenmesin: etiketler atılır, düz metin gösterilir
            .replace(/<br\s*\/?>/gi, " ")
            .replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&amp;/g, "&");
    }

    function listHas(list, value) {
        if (!list || !value) {
            return false;
        }
        const needle = String(value).trim().toLowerCase();
        for (let i = 0; i < list.length; ++i) {
            if (String(list[i]).trim().toLowerCase() === needle) {
                return true;
            }
        }
        return false;
    }

    // Listeler desktop entry (org.telegram.desktop) ya da uygulama adıyla (Telegram) eşleşir;
    // desktop-entry ipucu göndermeyen uygulamalar da böylece süzülebilir.
    function matches(list, desktopEntry, appName) {
        return root.listHas(list, desktopEntry) || root.listHas(list, appName);
    }

    function allowed(desktopEntry, appName) {
        if (root.allowedApps.length > 0 && !root.matches(root.allowedApps, desktopEntry, appName)) {
            return false;
        }
        if (root.matches(root.blockedApps, desktopEntry, appName)) {
            return false;
        }
        return true;
    }

    function timeMs(value) {
        if (value === undefined || value === null) {
            return 0;
        }
        if (value instanceof Date) {
            return value.getTime();
        }
        const parsed = new Date(value).getTime();
        return isNaN(parsed) ? 0 : parsed;
    }

    function refresh() {
        if (!watchedModel.valid) {
            root.cards = [];
            return;
        }

        let rowCount = 0;
        try {
            rowCount = watchedModel.rowCount();
        } catch (e) {
            rowCount = 0;
        }

        const rows = [];
        for (let i = 0; i < rowCount; ++i) {
            const idx = watchedModel.index(i, 0);
            const read = role => watchedModel.data(idx, role);
            const desktopEntry = String(read(NM.Notifications.DesktopEntryRole) || "");
            if (!root.allowed(desktopEntry, String(read(NM.Notifications.ApplicationNameRole) || ""))) {
                continue;
            }
            const summary = String(read(NM.Notifications.SummaryRole) || "");
            const body = String(read(NM.Notifications.BodyRole) || "");
            const appName = String(read(NM.Notifications.ApplicationNameRole) || desktopEntry || i18nd("plasma_applet_org.kde.plasma.notifications", "Application"));
            const appIcon = String(read(NM.Notifications.ApplicationIconNameRole) || read(NM.Notifications.IconNameRole) || "");
            const idValue = read(NM.Notifications.IdRole);
            const id = (idValue === undefined || idValue === null || String(idValue) === "")
                ? desktopEntry + "|" + summary + "|" + body
                : String(idValue);
            if (root._dismissed[id]) {
                continue;
            }
            const created = read(NM.Notifications.CreatedRole);
            const updated = read(NM.Notifications.UpdatedRole);
            let time = Math.max(root.timeMs(updated), root.timeMs(created));
            if (time <= 0) {
                if (root._seen[id] === undefined) {
                    root._seen[id] = Date.now();
                }
                time = root._seen[id];
            }
            rows.push({
                id: id,
                order: i,
                time: time,
                desktopEntry: desktopEntry,
                applicationName: appName,
                applicationIconName: appIcon,
                summary: summary,
                body: body
            });
        }

        rows.sort((a, b) => {
            if (b.time !== a.time) {
                return b.time - a.time;
            }
            const an = Number(a.id);
            const bn = Number(b.id);
            if (!isNaN(an) && !isNaN(bn) && an !== bn) {
                return bn - an;
            }
            return a.order - b.order;
        });

        const groups = [];
        const byKey = {};
        for (let i = 0; i < rows.length; ++i) {
            const row = rows[i];
            const key = (row.desktopEntry || row.applicationName || "_unknown").toLowerCase();
            if (byKey[key] === undefined) {
                const group = {
                    key: key,
                    ids: [row.id],
                    count: 1,
                    desktopEntry: row.desktopEntry,
                    applicationName: row.applicationName,
                    applicationIconName: row.applicationIconName,
                    summary: row.summary,
                    body: row.body,
                    time: row.time
                };
                byKey[key] = group;
                groups.push(group);
            } else {
                const group = byKey[key];
                group.ids.push(row.id);
                group.count += 1;
            }
        }

        root.cards = groups;
    }

    function dismiss(card) {
        const dismissed = Object.assign({}, root._dismissed);
        for (let i = 0; i < card.ids.length; ++i) {
            dismissed[card.ids[i]] = true;
        }
        root._dismissed = dismissed;
        root.refresh();
    }

    function relativeTime(time) {
        root._timeTick;
        if (!time || time <= 0) {
            return "";
        }
        const minutes = Math.floor((Date.now() - time) / 60000);
        if (minutes < 1) {
            return i18ndc("plasma_applet_org.kde.plasma.notifications", "Notification was added less than a minute ago, keep short", "now");
        }
        if (minutes < 60) {
            return i18ndcp("plasma_applet_org.kde.plasma.notifications", "Notification was added minutes ago, keep short", "%1 min", "%1 min", minutes);
        }
        const hours = Math.floor(minutes / 60);
        if (hours < 24) {
            return i18ndcp("plasma_applet_org.kde.plasma.notifications", "Notification was added hours ago, keep short", "%1 h", "%1 h", hours);
        }
        const days = Math.floor(hours / 24);
        return i18ndcp("plasma_applet_org.kde.plasma.notifications", "Notification was added days ago, keep short", "%1 d", "%1 d", days);
    }

    visible: options.showNotifications && watchedModel.valid && cards.length > 0

    Timer {
        interval: 60000
        running: root.visible
        repeat: true
        onTriggered: root._timeTick = Date.now()
    }

    onVisibleChanged: {
        if (visible) {
            root._timeTick = Date.now();
        }
    }

    Component.onCompleted: root.refresh()
    onContentModeChanged: root.refresh()
    onAllowedAppsChanged: root.refresh()
    onBlockedAppsChanged: root.refresh()
    onCardsChanged: root._timeTick = Date.now()

    Connections {
        target: watchedModel
        function onValidChanged() { root.refresh(); }
        function onRowsInserted() { root.refresh(); }
        function onRowsRemoved() { root.refresh(); }
        function onModelReset() { root.refresh(); }
        function onLayoutChanged() { root.refresh(); }
        function onDataChanged() { root.refresh(); }
    }

    ListView {
        id: listView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        readonly property real maxHeight: root.maxListHeight > 0
            ? root.maxListHeight
            : (Window.height > 0 ? Window.height * 0.5 : 400)
        height: Math.min(contentHeight, maxHeight)
        spacing: 10
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        model: root.cards

        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
            policy: QQC2.ScrollBar.AsNeeded
        }

        delegate: Rectangle {
            id: card
            property var info: modelData
            readonly property string mode: root.contentMode

            width: listView.width
            height: cardLayout.implicitHeight + 24
            radius: 16
            color: Qt.rgba(0, 0, 0, 0.55)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)

            RowLayout {
                id: cardLayout
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 14
                anchors.rightMargin: 10
                spacing: 12

                Kirigami.Icon {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    Layout.alignment: Qt.AlignTop
                    source: card.info.applicationIconName || "notifications"
                    isMask: String(source).endsWith("-symbolic")
                    color: root.ink
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: card.info.applicationName
                            color: root.ink
                            font.family: "Inter"
                            font.weight: Font.DemiBold
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        Text {
                            visible: card.info.count > 1
                            text: "×" + card.info.count
                            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.7)
                            font.family: "Inter"
                            font.weight: Font.DemiBold
                            font.pixelSize: 12
                        }

                        Text {
                            text: root.relativeTime(card.info.time)
                            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.65)
                            font.family: "Inter"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: card.mode === "hidden"
                        text: i18nd("plasma_applet_org.kde.plasma.notifications", "New notification")
                        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
                        font.family: "Inter"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: card.mode !== "hidden"
                        text: card.mode !== "hidden"
                              ? (card.info.summary !== ""
                                 ? card.info.summary
                                 : i18nd("plasma_applet_org.kde.plasma.notifications", "New notification"))
                              : ""
                        color: root.ink
                        font.family: "Inter"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: card.mode === "full" && text !== ""
                        text: card.mode === "full" ? root.cleanBody(card.info.body) : ""
                        textFormat: Text.PlainText
                        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.85)
                        font.family: "Inter"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }

                Item {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignTop

                    Rectangle {
                        anchors.fill: parent
                        radius: 11
                        color: closeArea.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            source: "window-close-symbolic"
                            isMask: true
                            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.75)
                        }
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.dismiss(card.info)
                    }
                }
            }
        }
    }
}
