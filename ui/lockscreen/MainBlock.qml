/*
    SPDX-FileCopyrightText: 2016 David Edmundson <davidedmundson@kde.org>
    SPDX-FileCopyrightText: Project Ro-ASD

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Templates as T

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker

import org.kde.breeze.components

import "../common" as Ro

SessionManagementScreen {
    id: sessionManager
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    property alias passwordInputVisible: passwordBox.visible
    // Formun altına eklenecek öğeler (kilit ekranında medya denetimleri)
    property alias formExtras: formExtrasColumn.data
    readonly property alias mainPasswordBox: passwordBox
    property bool lockScreenUiVisible: false
    property alias showPassword: passwordBox.showPassword

    // Model for the user list (passed from LockScreenUi)
    property var userListModel

    //the y position that should be ensured visible when the on screen keyboard is visible
    property int visibleBoundary: mapFromItem(loginButton, 0, 0).y
    onHeightChanged: visibleBoundary = mapFromItem(loginButton, 0, 0).y + loginButton.height + Kirigami.Units.smallSpacing
    /*
     * Login has been requested with the following username and password
     * If username field is visible, it will be taken from that, otherwise from the "name" property of the currentIndex
     */
    signal passwordResult(string password)

    onUserSelected: {
        const nextControl = (passwordBox.visible ? passwordBox : loginButton);
        // Don't startLogin() here, because the signal is connected to the
        // Escape key as well, for which it wouldn't make sense to trigger
        // login. Using TabFocusReason, so that the loginButton gets the
        // visual highlight.
        nextControl.forceActiveFocus(Qt.TabFocusReason);
    }

    function startLogin() {
        const password = passwordBox.text

        // This is partly because it looks nicer, but more importantly it
        // works round a Qt bug that can trigger if the app is closed with a
        // TextField focused.
        //
        // See https://bugreports.qt.io/browse/QTBUG-55460
        loginButton.forceActiveFocus();
        passwordResult(password);
    }

    // SessionManagementScreen'in kendi italik uyarı satırı (Caps Lock vb.) Ro formunun arkasında,
    // profil resminin üstünde çiziliyordu; aynı ileti formdaki satırda gösterildiği için gizlenir.
    Component.onCompleted: {
        for (const child of sessionManager.children) {
            for (const item of child.children) {
                if (item.textFormat === Text.PlainText && item.font && item.font.italic
                        && item.text === sessionManager.notificationMessage) {
                    item.visible = false;
                    return;
                }
            }
        }
    }

    // roSettings card mode
    readonly property bool card: typeof roSettings !== "undefined" && roSettings ? roSettings.card === true : false

    // Custom user list with selectedRealName, selectedIcon, selectedNeedsPassword properties (like RoLogin.qml)
    ListView {
        id: userList
        readonly property string selectedRealName: currentItem ? currentItem.displayName : ""
        readonly property string selectedIcon: currentItem ? currentItem.iconPath : ""
        readonly property bool selectedNeedsPassword: currentItem ? currentItem.needsPassword : true

        visible: false
        width: 1; height: 1
        model: sessionManager.userListModel
        currentIndex: 0
        delegate: Item {
            required property int index
            required property var model
            readonly property string userName: model.name || ""
            readonly property string displayName: model.realName || model.name || ""
            readonly property string iconPath: model.icon || ""
            readonly property bool needsPassword: model.needsPassword !== undefined ? model.needsPassword : true
        }
        onCurrentIndexChanged: {
            passwordBox.clear();
            Qt.callLater(() => passwordBox.forceActiveFocus());
        }
    }

    // Centered card container
    Item {
        id: cardContainer
        Layout.alignment: Qt.AlignCenter
        Layout.fillWidth: true
        Layout.fillHeight: true
        width: form.implicitWidth + (card ? 64 : 0)
        height: form.implicitHeight + (card ? 56 : 0)

        // Card background (glass card when card mode enabled)
        Rectangle {
            id: cardBackground
            anchors.fill: parent
            radius: 24
            color: card ? Qt.rgba(0.12, 0.125, 0.13, 0.62) : "transparent"
            border.width: card ? 1 : 0
            border.color: Qt.rgba(sessionManager.ink.r, sessionManager.ink.g, sessionManager.ink.b, 0.12)
        }

        ColumnLayout {
            id: form
            anchors.centerIn: parent
            width: 340
            spacing: 14

            Ro.RoAvatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 112
                Layout.preferredHeight: 112
                name: userList.selectedRealName
                source: userList.selectedIcon
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: form.width
                elide: Text.ElideRight
                text: userList.selectedRealName
                color: sessionManager.ink
                font.family: "Inter"
                font.weight: Font.DemiBold
                font.pixelSize: 22
            }

            // Multiple users - small avatar row
            Row {
                Layout.alignment: Qt.AlignHCenter
                visible: userList.count > 1
                spacing: 10
                Repeater {
                    model: sessionManager.userListModel
                    delegate: T.AbstractButton {
                        id: chip
                        required property int index
                        required property var model
                        width: 40; height: 40
                        hoverEnabled: true
                        Accessible.name: model.realName || model.name
                        onClicked: userList.currentIndex = index
                        contentItem: Item {
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -3
                                radius: width / 2
                                color: "transparent"
                                border.width: 2
                                border.color: Kirigami.Theme.highlightColor
                                visible: userList.currentIndex === chip.index
                            }
                            Ro.RoAvatar {
                                anchors.fill: parent
                                name: chip.model.realName || chip.model.name
                                source: chip.model.icon || ""
                                fill: Qt.rgba(sessionManager.ink.r, sessionManager.ink.g, sessionManager.ink.b, 0.18)
                                opacity: userList.currentIndex === chip.index || chip.hovered ? 1 : 0.7
                            }
                        }
                        T.ToolTip.visible: hovered
                        T.ToolTip.text: Accessible.name
                    }
                }
            }

            Item { Layout.preferredHeight: 2 }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                PlasmaExtras.PasswordField {
                    id: passwordBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    placeholderText: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")
                    focus: true
                    visible: userList.selectedNeedsPassword
                    font.family: "Inter"
                    font.pixelSize: 15
                    leftPadding: 16
                    background: Rectangle {
                        radius: 12
                        color: Qt.rgba(sessionManager.ink.r, sessionManager.ink.g, sessionManager.ink.b, 0.10)
                        border.width: passwordBox.activeFocus ? 2 : 1
                        border.color: passwordBox.activeFocus ? Kirigami.Theme.highlightColor : Qt.rgba(sessionManager.ink.r, sessionManager.ink.g, sessionManager.ink.b, 0.22)
                    }
                    onAccepted: if (sessionManager.lockScreenUiVisible) sessionManager.startLogin()
                    Keys.onEscapePressed: mainStack.currentItem.forceActiveFocus()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Left && !text) {
                            sessionManager.userList.decrementCurrentIndex();
                            event.accepted = true;
                        }
                        if (event.key === Qt.Key_Right && !text) {
                            sessionManager.userList.incrementCurrentIndex();
                            event.accepted = true;
                        }
                    }
                    Connections {
                        target: root
                        function onClearPassword() {
                            passwordBox.forceActiveFocus()
                            passwordBox.text = "";
                            passwordBox.text = Qt.binding(() => PasswordSync.password);
                        }
                        function onNotificationRepeated() {
                            sessionManager.playHighlightAnimation();
                        }
                    }
                }

                Ro.RoRoundButton {
                    id: loginButton
                    filled: true
                    diameter: 44
                    iconSize: 20
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button accessible only", "Unlock")
                    icon.name: LayoutMirroring.enabled ? "go-previous" : "go-next"
                    onClicked: sessionManager.startLogin()
                    Keys.onEnterPressed: clicked()
                    Keys.onReturnPressed: clicked()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: form.width
                Layout.preferredHeight: 18
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: notificationMessage
                color: Qt.rgba(sessionManager.ink.r, sessionManager.ink.g, sessionManager.ink.b, 0.9)
                font.family: "Inter"
                font.pixelSize: 13
            }

            // Parmak izi / akıllı kart ipuçları ve medya denetimleri formun içinde, parola kutusunun altında;
            // SessionManagementScreen'in kendi sütununda Ro formunun üstüne biniyorlardı.
            FailableLabel {
                kind: ScreenLocker.Authenticator.Fingerprint
                label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your fingerprint on the reader)")
            }
            FailableLabel {
                kind: ScreenLocker.Authenticator.Smartcard
                label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your smartcard)")
            }

            ColumnLayout {
                id: formExtrasColumn
                Layout.fillWidth: true
                spacing: 0
            }
        }
    }

    // Failable labels for fingerprint/smartcard
    component FailableLabel : PlasmaComponents3.Label {
        id: _failableLabel
        required property int kind
        required property string label

        visible: authenticator.authenticatorTypes & kind
        text: label
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        Layout.fillWidth: true

        RejectPasswordAnimation {
            id: _rejectAnimation
            target: _failableLabel
            onFinished: _timer.restart()
        }

        Connections {
            target: authenticator
            function onNoninteractiveError(kind, authenticator) {
                if (kind & _failableLabel.kind) {
                    _failableLabel.text = Qt.binding(() => authenticator.errorMessage)
                    _rejectAnimation.start()
                }
            }
        }
        Timer {
            id: _timer
            interval: Kirigami.Units.humanMoment
            onTriggered: {
                _failableLabel.text = Qt.binding(() => _failableLabel.label)
            }
        }
    }


    // StackView properties for transitions
    QQC2.StackView.onStatusChanged: {
        if (QQC2.StackView.status === QQC2.StackView.Activating) {
            passwordBox.clear();
            passwordBox.focus = true;
            root.notification = "";
        }
    }
}
