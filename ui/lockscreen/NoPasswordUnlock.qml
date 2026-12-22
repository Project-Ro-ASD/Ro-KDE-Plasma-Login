/*
    SPDX-FileCopyrightText: 2022 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: Project Ro-ASD

    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

import org.kde.plasma.components as PlasmaComponents3

import org.kde.breeze.components
import "../common" as Ro

SessionManagementScreen {
    id: noPasswordRoot
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
    focus: true

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 16

        Ro.RoAvatar {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 112
            Layout.preferredHeight: 112
            name: userListModel.count > 0 ? userListModel.get(0).realName : ""
            source: userListModel.count > 0 ? userListModel.get(0).icon : ""
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: userListModel.count > 0 ? userListModel.get(0).realName : ""
            color: noPasswordRoot.ink
            font.family: "Inter"
            font.weight: Font.DemiBold
            font.pixelSize: 22
        }

        PlasmaComponents3.Button {
            id: loginButton
            focus: true
            Layout.alignment: Qt.AlignHCenter
            text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button no-password unlock", "Unlock")
            icon.name: "unlock"
            onClicked: Qt.quit();
            Keys.onEnterPressed: clicked()
            Keys.onReturnPressed: clicked()
        }
    }

    Component.onCompleted: {
        forceActiveFocus();
    }
}
