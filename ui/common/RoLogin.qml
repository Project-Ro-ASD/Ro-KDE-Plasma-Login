// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-FileCopyrightText: Oliver Beard, David Edmundson (logic from plasma-login-manager Login.qml)
// SPDX-License-Identifier: LGPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Templates as T

import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

import org.kde.plasma.login as PlasmaLogin

// Ro giriş kutusu: avatar, ad, kullanıcı seçici, parola ve giriş oku.
// Durum eşitlemesi (birden çok ekran) KDE'nin Login.qml'iyle aynı.
Item {
    id: root
    // Açık renk düzeninde koyu lacivert, koyuda beyaz yazı
    readonly property color ink: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"

    property var userListModel
    property bool showUserList: true
    property bool showUsernamePrompt: !showUserList
    property bool loginScreenUiVisible: false
    property string notificationMessage
    property int userListCurrentIndex: 0
    property real fontSize: Kirigami.Theme.defaultFont.pointSize
    // 0: çıplak, 1: cam kart
    property int cardStyle: 0
    property real avatarSize: 112

    property alias userList: userList
    property Item mainPasswordBox: passwordBox
    readonly property alias formWidth: form.width

    signal loginRequest(string username, string password)

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    QQC2.StackView.onActivating: Qt.callLater(focusFirstVisibleFormControl)

    function focusFirstVisibleFormControl() {
        const nextControl = (userNameInput.visible && !userNameInput.text
            ? userNameInput
            : (passwordBox.visible ? passwordBox : loginButton));
        nextControl.forceActiveFocus(Qt.TabFocusReason);
    }

    function startLogin() {
        const username = showUsernamePrompt ? userNameInput.text : userList.selectedUser;
        const password = passwordBox.text;
        footer.enabled = false;
        mainStack.enabled = false;
        loginButton.forceActiveFocus();
        loginRequest(username, password);
    }

    // Seçili kullanıcının bilgileri; tek kullanıcıda liste gizli ama seçim buradan okunur
    ListView {
        id: userList
        readonly property string selectedUser: currentItem ? currentItem.userName : ""
        readonly property string selectedRealName: currentItem ? currentItem.displayName : ""
        readonly property string selectedIcon: currentItem ? currentItem.iconPath : ""
        readonly property bool selectedNeedsPassword: currentItem ? currentItem.needsPassword : true

        visible: false
        width: 1; height: 1
        model: root.userListModel
        currentIndex: root.userListCurrentIndex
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
            Qt.callLater(root.focusFirstVisibleFormControl);
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        implicitWidth: form.width + (root.cardStyle ? 2 * 32 : 0)
        implicitHeight: form.implicitHeight + (root.cardStyle ? 2 * 32 : 0)
        width: implicitWidth
        height: implicitHeight
        radius: 24
        color: root.cardStyle ? Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 0.62) : "transparent"
        border.width: root.cardStyle ? 1 : 0
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.12)

        ColumnLayout {
            id: form
            anchors.centerIn: parent
            width: 340
            spacing: 14

            RoAvatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: root.avatarSize
                Layout.preferredHeight: root.avatarSize
                name: root.showUsernamePrompt ? "" : userList.selectedRealName
                source: root.showUsernamePrompt ? "" : userList.selectedIcon
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: form.width
                elide: Text.ElideRight
                text: root.showUsernamePrompt ? i18nd("plasma_login", "Type in Username and Password") : userList.selectedRealName
                color: root.ink
                font.family: "Inter"
                font.weight: Font.DemiBold
                font.pixelSize: root.showUsernamePrompt ? 18 : 22
            }

            // Birden çok kullanıcı varsa küçük avatar sırası
            Row {
                Layout.alignment: Qt.AlignHCenter
                visible: !root.showUsernamePrompt && userList.count > 1
                spacing: 10
                Repeater {
                    model: root.showUsernamePrompt ? 0 : root.userListModel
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
                            RoAvatar {
                                anchors.fill: parent
                                name: chip.model.realName || chip.model.name
                                source: chip.model.icon || ""
                                fill: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)
                                opacity: userList.currentIndex === chip.index || chip.hovered ? 1 : 0.7
                            }
                        }
                        T.ToolTip.visible: hovered
                        T.ToolTip.text: Accessible.name
                    }
                }
            }

            Item { Layout.preferredHeight: 2 }

            PlasmaComponents3.TextField {
                id: userNameInput
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                visible: root.showUsernamePrompt
                focus: root.showUsernamePrompt
                placeholderText: i18nd("plasma_login", "Username")
                font.family: "Inter"
                font.pixelSize: 15
                leftPadding: 16
                background: Rectangle {
                    radius: 12
                    color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
                    border.width: userNameInput.activeFocus ? 2 : 1
                    border.color: userNameInput.activeFocus ? Kirigami.Theme.highlightColor : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.22)
                }
                onAccepted: if (root.loginScreenUiVisible) passwordBox.forceActiveFocus()
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                PlasmaExtras.PasswordField {
                    id: passwordBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    placeholderText: i18nd("plasma_login", "Password")
                    focus: !root.showUsernamePrompt
                    visible: root.showUsernamePrompt || userList.selectedNeedsPassword
                    font.family: "Inter"
                    font.pixelSize: 15
                    leftPadding: 16
                    background: Rectangle {
                        radius: 12
                        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
                        border.width: passwordBox.activeFocus ? 2 : 1
                        border.color: passwordBox.activeFocus ? Kirigami.Theme.highlightColor : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.22)
                    }
                    onAccepted: if (root.loginScreenUiVisible) root.startLogin()
                    Keys.onEscapePressed: mainStack.currentItem.forceActiveFocus()
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Left && !text) {
                            userList.decrementCurrentIndex();
                            event.accepted = true;
                        }
                        if (event.key === Qt.Key_Right && !text) {
                            userList.incrementCurrentIndex();
                            event.accepted = true;
                        }
                    }
                    Connections {
                        target: PlasmaLogin.Authenticator
                        function onLoginFailed() {
                            passwordBox.selectAll();
                            passwordBox.forceActiveFocus();
                        }
                    }
                }

                RoRoundButton {
                    id: loginButton
                    filled: true
                    diameter: 44
                    iconSize: 20
                    text: i18nd("plasma_login", "Log In")
                    icon.name: root.LayoutMirroring.enabled ? "go-previous" : "go-next"
                    onClicked: root.startLogin()
                    Keys.onEnterPressed: clicked()
                    Keys.onReturnPressed: clicked()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: form.width
                // Kart yokken yer ayrılmış kalır; kartta mesaj yoksa hiç yer kaplamaz.
                visible: root.cardStyle === 0 || text.length > 0
                Layout.preferredHeight: visible ? 18 : 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.notificationMessage
                color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.9)
                font.family: "Inter"
                font.pixelSize: 13
            }

            Item {
                id: sessionButtonContainer
                Layout.alignment: Qt.AlignHCenter
                visible: sessionButton.visible && implicitHeight > 0
                implicitWidth: sessionButton.implicitWidth
                implicitHeight: sessionButton.visible ? sessionButton.implicitHeight : 0

                PlasmaLogin.SessionButton {
                    id: sessionButton
                    anchors.centerIn: parent
                }
            }
        }
    }

    // Çok ekranlı durum eşitlemesi: KDE Login.qml'deki ile aynı
    Item {
        id: sync
        readonly property bool isUserList: root.showUserList && !root.showUsernamePrompt

        Component.onCompleted: {
            if (sync.isUserList) {
                userList.currentIndex = PlasmaLogin.GreeterState.userListIndex;
                passwordBox.text = PlasmaLogin.GreeterState.userListPassword;
            } else {
                userNameInput.text = PlasmaLogin.StateConfig.lastLoggedInUser;
                passwordBox.text = PlasmaLogin.GreeterState.userPromptPassword;
                root.focusFirstVisibleFormControl();
            }
            passwordBox.showPassword = PlasmaLogin.GreeterState.showPassword;
        }

        Connections {
            target: userList
            function onCurrentIndexChanged() {
                if (sync.isUserList && PlasmaLogin.GreeterState.userListIndex != userList.currentIndex) {
                    PlasmaLogin.GreeterState.userListIndex = userList.currentIndex;
                }
            }
        }
        Connections {
            target: userNameInput
            function onTextChanged() {
                if (!sync.isUserList && PlasmaLogin.GreeterState.userPromptUsername != userNameInput.text) {
                    PlasmaLogin.GreeterState.userPromptUsername = userNameInput.text;
                }
            }
        }
        Connections {
            target: passwordBox
            function onTextChanged() {
                if (sync.isUserList) {
                    if (PlasmaLogin.GreeterState.userListPassword != passwordBox.text) {
                        PlasmaLogin.GreeterState.userListPassword = passwordBox.text;
                    }
                } else if (PlasmaLogin.GreeterState.userPromptPassword != passwordBox.text) {
                    PlasmaLogin.GreeterState.userPromptPassword = passwordBox.text;
                }
            }
            function onShowPasswordChanged() {
                if (PlasmaLogin.GreeterState.showPassword != passwordBox.showPassword) {
                    PlasmaLogin.GreeterState.showPassword = passwordBox.showPassword;
                }
            }
        }
        Connections {
            target: PlasmaLogin.GreeterState
            function onUserListIndexChanged() {
                if (sync.isUserList && userList.currentIndex != PlasmaLogin.GreeterState.userListIndex) {
                    userList.currentIndex = PlasmaLogin.GreeterState.userListIndex;
                }
            }
            function onUserListPasswordChanged() {
                if (sync.isUserList && passwordBox.text != PlasmaLogin.GreeterState.userListPassword) {
                    passwordBox.text = PlasmaLogin.GreeterState.userListPassword;
                }
            }
            function onUserPromptUsernameChanged() {
                if (!sync.isUserList && userNameInput.text != PlasmaLogin.GreeterState.userPromptUsername) {
                    userNameInput.text = PlasmaLogin.GreeterState.userPromptUsername;
                }
            }
            function onUserPromptPasswordChanged() {
                if (!sync.isUserList && passwordBox.text != PlasmaLogin.GreeterState.userPromptPassword) {
                    passwordBox.text = PlasmaLogin.GreeterState.userPromptPassword;
                }
            }
            function onShowPasswordChanged() {
                if (passwordBox.showPassword != PlasmaLogin.GreeterState.showPassword) {
                    passwordBox.showPassword = PlasmaLogin.GreeterState.showPassword;
                }
            }
        }
    }
}
