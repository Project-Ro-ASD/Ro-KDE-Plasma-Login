// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-FileCopyrightText: Oliver Beard, David Edmundson (logic from plasma-login-manager Main.qml)
// SPDX-License-Identifier: LGPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.breeze.components as BreezeComponents
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.workspace.keyboardlayout as Keyboards

import org.kde.plasma.login as PlasmaLogin
import "file:///usr/share/ro-theme/qml/org/ro/theme" as RoTheme

// Ro giriş ekranı. Görünüm ayarlardan gelir: cam kart ve şafak sahnesi isteğe bağlı.
Item {
    id: root
    // QQuickView (SizeRootObjectToView) kök öğeyi doğrudan boyutlandırır
    implicitWidth: 800
    implicitHeight: 600

    // roSettings eski ikilide olmayabilir, savunmalı oku
    readonly property bool card: typeof roSettings !== "undefined" && roSettings ? roSettings.card === true : false
    readonly property bool dawn: typeof roSettings !== "undefined" && roSettings ? roSettings.background === "dawn" : false
    property string notificationMessage
    // Deneme kipinde (--test) güç düğmelerinin hepsi gösterilir, görünüm denetlenebilsin
    readonly property bool testMode: Qt.application.arguments.indexOf("--test") !== -1

    // Renk düzeni açık mı: pencere kümesinden okunur (Complementary hep koyudur)
    Item {
        id: schemeProbe
        // visible: false olursa Kirigami teması bağlanmaz
        width: 0
        height: 0
        Kirigami.Theme.colorSet: Kirigami.Theme.Window
        Kirigami.Theme.inherit: false
        readonly property color bg: Kirigami.Theme.backgroundColor
    }
    readonly property bool lightScheme: Kirigami.ColorUtils.brightnessForColor(schemeProbe.bg) === Kirigami.ColorUtils.Light

    Kirigami.Theme.colorSet: lightScheme ? Kirigami.Theme.Window : Kirigami.Theme.Complementary
    Kirigami.Theme.inherit: false

    RoOptions {
        id: options
        userFile: ""
    }

    function greeterStatusX() {
        const pos = options.statusPosition;
        if (pos === "top-left" || pos === "bottom-left") {
            return 32;
        }
        if (pos === "clock" && clock.visible) {
            return Math.round(clock.x + (clock.width - statusRow.width) / 2);
        }
        // Sağ altta güç düğmesiyle aynı sağ boşluk
        const right = pos === "bottom-right" ? 16 : 32;
        return Math.round(loginScreenRoot.width - statusRow.width - right);
    }

    function greeterStatusY() {
        const pos = options.statusPosition;
        if (pos === "bottom-left") {
            return Math.round(loginScreenRoot.height - statusRow.height - 32);
        }
        if (pos === "bottom-right") {
            return Math.round(actions.y - statusRow.height - 4);
        }
        if (pos === "clock" && clock.visible) {
            return Math.round(clock.y + clock.height + 10);
        }
        return 32;
    }

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    BreezeComponents.RejectPasswordAnimation {
        id: rejectPasswordAnimation
        target: mainStack
    }

    PlasmaLogin.GreeterEventFilter {
        window: root.Window.window
        onKeyPressed: Qt.callLater(() => PlasmaLogin.GreeterState.activateWindow(loginScreenRoot.Window.window))
        onEscapeKeyPressed: {
            PlasmaLogin.GreeterState.timeoutWindow(loginScreenRoot.Window.window);
            if (Keyboards.KWinVirtualKeyboard.visible) {
                Keyboards.KWinVirtualKeyboard.active = false;
            }
            PlasmaLogin.GreeterState.clearPasswords();
        }
    }

    // Şafak sahnesi duvar kâğıdının yerine geçer (sihirbazla aynı sahne)
    Loader {
        anchors.fill: parent
        active: root.dawn
        sourceComponent: RoTheme.DawnScene {
            progress: 1
            dark: true
            sunStyle: 1
            // Tepeler ve güneş giriş kutusunun altında kalır
            clearY: root.height / 2 + 40 + 190
            contentBottom: root.height / 2 + 40 + 190
            reducedMotion: Kirigami.Units.longDuration === 0
        }
    }

    // Cam kartta yazıların okunması için hafif karartma (şafak sahnesinde yok)
    Rectangle {
        anchors.fill: parent
        visible: root.card && !root.dawn
        color: Qt.rgba(0, 0, 0, root.lightScheme ? 0 : (loginScreenRoot.uiVisible ? 0.28 : 0.12))
        Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration } }
    }

    function notificationText() {
        const parts = [];
        if (capsLockState.locked) {
            parts.push(i18nd("plasma_login", "Caps Lock is on"));
        }
        if (root.notificationMessage) {
            parts.push(root.notificationMessage);
        }
        return parts.join(" • ");
    }

    MouseArea {
        id: loginScreenRoot
        anchors.fill: parent
        hoverEnabled: true

        property bool uiVisible: PlasmaLogin.GreeterState.activeWindow === Window.window

        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        onPressed: PlasmaLogin.GreeterState.activateWindow(Window.window)
        onPositionChanged: PlasmaLogin.GreeterState.activateWindow(Window.window)


        RoClock {
            id: clock
            visible: PlasmaLogin.Settings.showClock
            // Tam genişliğe yayıp iç hizalamayla ortala; geometri değişince kaymasın
            anchors.left: parent.left
            anchors.right: parent.right
            y: Math.round(loginScreenRoot.height * 0.12)
            timeSize: 96
        }

        // Durum satırı ve hızlı ayarlar paneli; ağ döşemeleri giriş ekranında salt okunurdur
        RoQuickSettings {
            id: statusRow
            x: root.greeterStatusX()
            y: root.greeterStatusY()
            userFile: ""
            wallpaperItem: null
            translationDomain: "plasma_login"
            dndSupported: false
            brightnessSupported: false
            networkTogglesAllowed: false
            opacity: loginScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
        }

        QQC2.StackView {
            id: mainStack
            // Pencere boyutu değişince de her zaman ortada kalsın
            x: Math.round((loginScreenRoot.width - width) / 2)
            y: Math.round((loginScreenRoot.height - height) / 2 + 40)
            width: 460
            height: 460
            focus: true
            hoverEnabled: true

            opacity: loginScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }

            Connections {
                target: PlasmaLogin.GreeterState
                function onLoginStateChanged() {
                    switch (PlasmaLogin.GreeterState.loginState) {
                        case PlasmaLogin.GreeterState.LoginState.UserList:
                            if (mainStack.depth === 2) mainStack.pop();
                            return;
                        case PlasmaLogin.GreeterState.LoginState.UserPrompt:
                            if (mainStack.depth === 1) mainStack.push(userPromptComponent);
                            return;
                    }
                }
            }

            initialItem: RoLogin {
                id: userListComponent
                cardStyle: root.card ? 1 : 0
                userListModel: PlasmaLogin.UserModel
                loginScreenUiVisible: loginScreenRoot.uiVisible
                showUserList: !PlasmaLogin.GreeterState.beyondUserLimit
                notificationMessage: root.notificationText()
                userListCurrentIndex: {
                    const preselected = PlasmaLogin.UserModel.indexOfData(PlasmaLogin.Settings.preselectedUser, PlasmaLogin.UserModel.NameRole);
                    const last = PlasmaLogin.UserModel.indexOfData(PlasmaLogin.StateConfig.lastLoggedInUser, PlasmaLogin.UserModel.NameRole);
                    return preselected !== -1 ? preselected : (last !== -1 ? last : 0);
                }
                onLoginRequest: (username, password) => root.handleLoginRequest(username, password)
            }

            popEnter: Transition { OpacityAnimator { from: 0; to: 1; duration: Kirigami.Units.longDuration } }
            popExit: Transition { OpacityAnimator { from: 1; to: 0; duration: Kirigami.Units.longDuration } }
            pushEnter: Transition { OpacityAnimator { from: 0; to: 1; duration: Kirigami.Units.longDuration } }
            pushExit: Transition { OpacityAnimator { from: 1; to: 0; duration: Kirigami.Units.longDuration } }
        }

        Component {
            id: userPromptComponent
            RoLogin {
                cardStyle: root.card ? 1 : 0
                showUsernamePrompt: true
                loginScreenUiVisible: loginScreenRoot.uiVisible
                notificationMessage: root.notificationText()
                userListModel: 0
                onLoginRequest: (username, password) => root.handleLoginRequest(username, password)
            }
        }

        // Pil en alt satırda, alt çubuğun sağ ucunda; yüzde simgenin solunda
        RoBattery {
            id: battery
            vertical: options.batteryStyle === "vertical"
            labelFirst: true
            showLabel: options.showBatteryPercentage
            pillScale: 0.75
            // KDE'deki gibi sağ alt köşeye yapışık
            anchors.right: parent.right
            anchors.rightMargin: footer.anchors.margins * 2
            anchors.verticalCenter: footer.verticalCenter
            opacity: loginScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
        }

        // Güç ve kullanıcı menüsü: sağ altta, alt çubuğun üstünde sağa yaslı
        RoPowerMenu {
            id: actions
            // Kilit ekranıyla aynı boy
            diameter: 40
            iconSize: 20
            opacity: loginScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
            anchors.bottom: footer.top
            anchors.bottomMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 16

            // Sıra: diğer kullanıcı, uyku, yeniden başlat, kapat (güç düğmesinden sola doğru)
            entries: [
                {
                    visible: true,
                    icon: mainStack.depth === 1 ? "system-switch-user" : "system-users",
                    text: mainStack.depth === 1
                        ? i18ndc("plasma_login", "For switching to a username and password prompt", "Other…")
                        : i18nd("plasma_login", "List Users"),
                    action: () => {
                        PlasmaLogin.GreeterState.loginState = mainStack.depth === 1
                            ? PlasmaLogin.GreeterState.LoginState.UserPrompt
                            : PlasmaLogin.GreeterState.LoginState.UserList;
                    }
                },
                {
                    visible: root.testMode || PlasmaLogin.SessionManagement.canSuspend,
                    icon: "system-suspend",
                    text: i18ndc("plasma_login", "Suspend to RAM", "Sleep"),
                    action: () => {
                        PlasmaLogin.GreeterState.clearPasswords();
                        PlasmaLogin.SessionManagement.suspend();
                    }
                },
                {
                    visible: root.testMode || PlasmaLogin.SessionManagement.canReboot,
                    icon: "system-reboot",
                    text: i18nd("plasma_login", "Restart"),
                    confirm: { now: i18nd("plasma_shell_org.kde.plasma.desktop", "&Restart Now").replace("&", ""), countdown: n => i18ndp("plasma_shell_org.kde.plasma.desktop", "Restarting in 1 second", "Restarting in %1 seconds", n) },
                    action: () => PlasmaLogin.SessionManagement.requestReboot(PlasmaLogin.SessionManagement.ConfirmationMode.Skip)
                },
                {
                    visible: root.testMode || PlasmaLogin.SessionManagement.canShutdown,
                    icon: "system-shutdown",
                    text: i18nd("plasma_login", "Shut Down"),
                    confirm: { now: i18nd("plasma_shell_org.kde.plasma.desktop", "&Shut Down Now").replace("&", ""), countdown: n => i18ndp("plasma_shell_org.kde.plasma.desktop", "Shutting down in 1 second", "Shutting down in %1 seconds", n) },
                    action: () => PlasmaLogin.SessionManagement.requestShutdown(PlasmaLogin.SessionManagement.ConfirmationMode.Skip)
                }
            ]
        }

        RowLayout {
            id: footer
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                margins: Kirigami.Units.smallSpacing
            }
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.ToolButton {
                id: virtualKeyboardButton

                focusPolicy: Qt.TabFocus
                text: Keyboards.KWinVirtualKeyboard.visible
                    ? i18ndc("plasma_login", "@action:button", "Hide On-Screen Keyboard")
                    : i18ndc("plasma_login", "@action:button", "Show On-Screen Keyboard")
                icon.name: Keyboards.KWinVirtualKeyboard.visible ? "input-keyboard-virtual-hide" : "input-keyboard-virtual-show"
                onClicked: {
                    if (Keyboards.KWinVirtualKeyboard.visible) {
                        Keyboards.KWinVirtualKeyboard.active = false;
                    } else {
                        // Parola kutusu odak kaybetmesin, ekran klavyesi tuşları ona gitsin
                        userListComponent.mainPasswordBox.forceActiveFocus();
                        Keyboards.KWinVirtualKeyboard.forceActivate();
                    }
                }

                Layout.fillHeight: true
                containmentMask: Item {
                    parent: virtualKeyboardButton
                    anchors.fill: parent
                    anchors.leftMargin: -footer.anchors.margins
                    anchors.bottomMargin: -footer.anchors.margins
                }
            }

            PlasmaComponents3.ToolButton {
                id: keyboardButton

                focusPolicy: Qt.TabFocus
                Accessible.description: i18ndc("plasma_login", "Button to change keyboard layout", "Switch layout")
                icon.name: "input-keyboard"

                PW.KeyboardLayoutSwitcher {
                    id: keyboardLayoutSwitcher

                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                }

                text: keyboardLayoutSwitcher.layoutNames.longName
                onClicked: keyboardLayoutSwitcher.keyboardLayout.switchToNextLayout()

                visible: keyboardLayoutSwitcher.hasMultipleKeyboardLayouts

                Layout.fillHeight: true
                containmentMask: Item {
                    parent: keyboardButton
                    anchors.fill: parent
                    anchors.leftMargin: virtualKeyboardButton.visible ? 0 : -footer.anchors.margins
                    anchors.bottomMargin: -footer.anchors.margins
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }

    function handleLoginRequest(username, password) {
        root.notificationMessage = "";
        PlasmaLogin.GreeterState.handleLoginRequest(username, password);
    }

    Connections {
        target: PlasmaLogin.Authenticator
        function onInformationMessage(message) {
            notificationResetTimer.stop();
            root.notificationMessage = message;
        }
        function onLoginFailed() {
            root.notificationMessage = i18nd("plasma_login", "Login Failed");
            notificationResetTimer.start();
            footer.enabled = true;
            mainStack.enabled = true;
            rejectPasswordAnimation.start();
        }
        function onLoginSucceeded() {
            mainStack.opacity = 0;
            footer.opacity = 0;
            actions.opacity = 0;
        }
    }

    Timer {
        id: notificationResetTimer
        interval: 3000
        onTriggered: root.notificationMessage = ""
    }
}
