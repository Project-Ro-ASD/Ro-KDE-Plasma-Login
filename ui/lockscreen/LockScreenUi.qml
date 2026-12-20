/*
    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>
    SPDX-FileCopyrightText: 2026 Kristen McWilliam <kristen@kde.org>
    SPDX-FileCopyrightText: Project Ro-ASD

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore
import Qt5Compat.GraphicalEffects

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.accessibility
import org.kde.plasma.workspace.components as PW
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker
import org.kde.ki18n

import org.kde.plasma.private.sessions
import org.kde.breeze.components

import "../common" as Ro

Item {
    id: lockScreenUi

    // If we're using software rendering, draw outlines instead of shadows
    // See https://bugs.kde.org/show_bug.cgi?id=398317
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    // Whether we expect a given authenticator to prompt for a credential at all.
    // This is a shortcut around the NoPasswordUnlock.qml screen when dealing with prompt-less authenticators.
    property bool expectingPrompt: false // this is set for real when an authenticator is selected
    // <!* Whether we are expected to visualize the prompt message for the authenticator *>
    property bool showPrompt: false // this is set for real when an authenticator is selected

    function handleMessage(msg) {
        if (!root.notification) {
            root.notification += msg;
        } else if (root.notification.includes(msg)) {
            root.notificationRepeated();
        } else {
            root.notification += "\n" + msg
        }
        lockScreenRoot.uiVisible = true
    }

    function doSuspend() { sessionManagement.suspend(); }
    function doHibernate() { sessionManagement.hibernate(); }
    function doSwitchUser() { sessionManagement.switchUser(); }

    property string pendingPassword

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

    readonly property url optionsFile: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/ro-plasma-loginrc"

    Ro.RoOptions {
        id: roOptions
        userFile: lockScreenUi.optionsFile
    }

    function statusRowX() {
        const pos = roOptions.statusPosition;
        if (pos === "top-left") {
            return 32;
        }
        if (pos === "bottom-left") {
            let last = null;
            if (keyboardButton.visible) {
                last = keyboardButton;
            } else if (virtualKeyboardButton.visible) {
                last = virtualKeyboardButton;
            }
            if (last) {
                return Math.round(footer.x + last.x + last.width + footer.spacing);
            }
            return Math.round(footer.x);
        }
        if (pos === "clock") {
            return Math.round(clock.x + (clock.width - statusRow.width) / 2);
        }
        // Sağ altta güç düğmesiyle aynı sağ boşluk
        const right = pos === "bottom-right" ? 16 : 32;
        return Math.round(lockScreenRoot.width - statusRow.width - right);
    }

    function statusRowY() {
        const pos = roOptions.statusPosition;
        if (pos === "bottom-left") {
            return Math.round(footer.y + (footer.height - statusRow.height) / 2);
        }
        if (pos === "bottom-right") {
            return Math.round(actionButtons.y - statusRow.height - 4);
        }
        if (pos === "clock") {
            return Math.round(clock.y + clock.height + 10);
        }
        return 32;
    }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) { // if this is coming from the noninteractive authenticators
                return;
            }
            const msg = i18ndc("kscreenlocker_greet", "@info:status", "Unlocking failed");
            lockScreenUi.handleMessage(msg);
            root.clearPassword();
            authenticator.startAuthenticating();
            notificationRemoveTimer.restart();
            rejectPasswordAnimation.start();
        }

        function onSucceeded() {
            // This is important. It stops the all pending authentication processes, preventing timeouts etc.
            authenticator.stopAuthenticating()

            if (!lockScreenUi.expectingPrompt) {
                Qt.quit()
            }
            if (authenticator.hadPrompt) {
                Qt.quit();
            } else {
                mainStack.replace(null, Qt.resolvedUrl("NoPasswordUnlock.qml"),
                    {
                        userListModel: users
                    },
                    StackView.Immediate,
                );
                mainStack.forceActiveFocus();
            }
        }

        function onInfoMessageChanged() {
            lockScreenUi.handleMessage(authenticator.infoMessage);
        }

        function onErrorMessageChanged() {
            lockScreenUi.handleMessage(authenticator.errorMessage);
        }

        function onPromptChanged() {
            lockScreenUi.handleMessage(authenticator.prompt);
        }
        function onPromptForSecretChanged() {
            mainBlock.showPassword = false;
            mainBlock.mainPasswordBox.forceActiveFocus();
            if (lockScreenUi.showPrompt) {
                lockScreenUi.handleMessage(authenticator.promptForSecret);
            }
        }
    }

    SessionManagement {
        id: sessionManagement
    }

    AccessibilityStatus {
        id: accessibilityStatus
    }

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Connections {
        target: sessionManagement
        function onAboutToSuspend() {
            root.clearPassword();
        }
    }

    RejectPasswordAnimation {
        id: rejectPasswordAnimation
        target: mainBlock
    }

    MouseArea {
        id: lockScreenRoot

        property bool uiVisible: false
        property bool seenPositionChange: false
        property bool blockUI: containsMouse && (mainStack.depth > 1 || mainBlock.mainPasswordBox.text.length > 0 || Keyboards.KWinVirtualKeyboard.visible)

        x: parent.x
        y: parent.y
        width: parent.width
        height: parent.height
        hoverEnabled: true
        cursorShape: uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        drag.filterChildren: true
        onPressed: uiVisible = true;
        onPositionChanged: {
            uiVisible = seenPositionChange;
            seenPositionChange = true;
        }
        onUiVisibleChanged: {
            if (uiVisible) {
                Window.window.requestActivate();
            }

            if (blockUI) {
                fadeoutTimer.running = false;
            } else if (uiVisible) {
                fadeoutTimer.restart();
            }
            authenticator.startAuthenticating();
        }

        Timer { // heart beat keeping the backend active for as long as we are in visible state
            interval: 1000
            running: !authenticator.unlocked && parent.uiVisible
            repeat: true
            onTriggered: authenticator.startAuthenticating()
        }

        onBlockUIChanged: {
            if (blockUI) {
                fadeoutTimer.running = false;
                uiVisible = true;
            } else {
                fadeoutTimer.restart();
            }
        }
        ScreenLocker.ActiveScreenMonitor {
            id: activeScreenMonitor
            lockscreenState: ScreenLocker.LockscreenState
            window: lockScreenRoot.Window.window
            onActiveChanged: {
                if(!active) {
                    lockScreenRoot.uiVisible = false;
                }
            }
        }
        Keys.onEscapePressed: {
            // If the escape key is pressed, kscreenlocker will turn off the screen.
            // We do not want to show the password prompt in this case.
            if (uiVisible) {
                uiVisible = false;
                if (Keyboards.KWinVirtualKeyboard.visible) {
                    Keyboards.KWinVirtualKeyboard.active = false;
                }
                root.clearPassword();
            }
        }
        Keys.onPressed: event => {
            uiVisible = true;
            event.accepted = false;
        }
        Timer {
            id: fadeoutTimer
            interval: 10000
            onTriggered: {
                if (!lockScreenRoot.blockUI) {
                    mainBlock.mainPasswordBox.showPassword = false;
                    lockScreenRoot.uiVisible = false;
                }
            }
        }
        Timer {
            id: notificationRemoveTimer
            interval: 3000
            onTriggered: root.notification = ""
        }

        PropertyAnimation {
            id: launchAnimation
            target: lockScreenRoot
            property: "opacity"
            from: 0
            to: 1
            duration: Kirigami.Units.veryLongDuration * 2
        }

        Component.onCompleted: launchAnimation.start();

        WallpaperFader {
            id: wallpaperFader
            anchors.fill: parent
            state: lockScreenRoot.uiVisible ? "on" : "off"
            mainStack: mainStack
            footer: footer
            clock: clock
            alwaysShowClock: config.alwaysShowClock && !config.hideClockWhenIdle

            Component.onCompleted: source = wallpaper
        }

        Ro.RoClock {
            id: clock
            visible: config.alwaysShowClock
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.12
            timeSize: 96

            // Saatle birlikte solup belirir; veri Ro hava durumu bileşeninden gelir
            Ro.RoWeather {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                ink: clock.ink
                textSize: Math.round(clock.timeSize * 0.22)
            }
        }

        ListModel {
            id: users

            Component.onCompleted: {
                users.append({
                    name: kscreenlocker_userName,
                    realName: kscreenlocker_userName,
                    icon: kscreenlocker_userImage !== ""
                          ? "file://" + kscreenlocker_userImage.split("/").map(encodeURIComponent).join("/")
                          : "",
                })
            }
        }

        StackView {
            id: mainStack
            anchors {
                left: parent.left
                right: parent.right
            }
            height: lockScreenRoot.height + Kirigami.Units.gridUnit * 3
            focus: true //StackView is an implicit focus scope, so we need to give this focus so the item inside will have it

            // this isn't implicit, otherwise items still get processed for the scenegraph
            visible: opacity > 0

            initialItem: MainBlock {
                id: mainBlock
                lockScreenUiVisible: lockScreenRoot.uiVisible

                showUserList: userList.y + mainStack.y > 0

                StackView.onStatusChanged: {
                    // prepare for presenting again to the user
                    if (StackView.status === StackView.Activating) {
                        mainPasswordBox.clear();
                        mainPasswordBox.focus = true;
                        root.notification = "";
                    }
                }
                userListModel: users

                authenticationTypeItem: RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    visible: authenticationTypeRepeater.count > 1
                    spacing: 12

                    Repeater {
                        id: authenticationTypeRepeater
                        model: ScreenLocker.AuthenticatorModel

                        delegate: Ro.RoRoundButton {
                            required property int type
                            required property string iconName
                            required property bool passwordField
                            required property bool expectingPrompt
                            required property string tooltip
                            required property bool showPrompt
                            required property bool functional

                            onFunctionalChanged: {
                                if (functional) {
                                    return
                                }
                                root.notification = ""
                                mainBlock.passwordInputVisible = false
                                lockScreenUi.handleMessage(KI18n.i18ndc(
                                    "kscreenlocker_greet",
                                    "@info:status",
                                    "This authentication method is not functioning correctly. Please try another method, and check your system configuration."))
                            }

                            enabled: functional
                            showLabel: false
                            diameter: 40
                            iconSize: 20
                            icon.name: iconName
                            icon.color: functional ? undefined : Kirigami.Theme.negativeTextColor
                            checked: authenticator.authenticator === type
                            onClicked: {
                                authenticator.authenticator = type
                                root.notification = ""
                                mainBlock.passwordInputVisible = passwordField
                                lockScreenUi.expectingPrompt = expectingPrompt
                                lockScreenUi.showPrompt = showPrompt
                            }

                            PlasmaComponents3.ToolTip.text: tooltip
                            PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                            PlasmaComponents3.ToolTip.visible: hovered

                            Component.onCompleted: {
                                if (checked) {
                                    clicked()
                                }
                            }
                        }
                    }
                }

                notificationMessage: {
                    const parts = [];
                    if (capsLockState.locked) {
                        parts.push(i18ndc("kscreenlocker_greet", "@info:status", "Caps Lock is on"));
                    }
                    if (accessibilityStatus.slowKeysEnabled) {
                        parts.push(i18ndc("kscreenlocker_greet", "@info:status", "Slow Keys are enabled"));
                    }
                    if (root.notification) {
                        parts.push(root.notification);
                    }
                    return parts.join(" • ");
                }

                onPasswordResult: password => {
                    if (authenticator.pamTimeout) {
                        lockScreenUi.pendingPassword = password
                        mainBlock.enabled = false
                    } else {
                        authenticator.respond(password)
                    }
                }

                actionItems: []

                formExtras: [
                    Loader {
                        Layout.topMargin: Kirigami.Units.smallSpacing // some distance to the password field
                        Layout.fillWidth: true
                        Layout.preferredHeight: item ? item.implicitHeight : 0
                        active: config.showMediaControls
                        source: "MediaControls.qml"
                    }
                ]
            }
        }

        Loader {
            z: 2
            active: root.viewVisible
            source: "LockOsd.qml"
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Kirigami.Units.gridUnit
            }
        }

        // Note: Containment masks stretch clickable area of their buttons to
        // the screen edges, essentially making them adhere to Fitts's law.
        // Due to virtual keyboard button having an icon, buttons may have
        // different heights, so fillHeight is required.
        //
        // Note for contributors: Keep this in sync with SDDM Main.qml footer.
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
                text: i18ndc("kscreenlocker_greet", "Button to show/hide virtual keyboard", "Virtual Keyboard")
                icon.name: Keyboards.KWinVirtualKeyboard.visible ? "input-keyboard-virtual-on" : "input-keyboard-virtual-off"
                onClicked: {
                    if (Keyboards.KWinVirtualKeyboard.visible) {
                        Keyboards.KWinVirtualKeyboard.active = false;
                    } else {
                        // Otherwise the password field loses focus and on-screen keyboard
                        // keystrokes get eaten
                        mainBlock.mainPasswordBox.forceActiveFocus();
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
                Accessible.description: i18ndc("kscreenlocker_greet", "Button to change keyboard layout", "Switch layout")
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

        // Kilit ekranı bildirimleri: solda ya da sağda, dikey ortada
        RoNotifications {
            id: lockNotifications
            anchors.verticalCenter: parent.verticalCenter
            x: roOptions.notificationPosition === "right" ? parent.width - width - 32 : 32
            width: Math.min(340, Math.max(200, parent.width * 0.28))
            maxListHeight: parent.height * 0.5
            userFile: lockScreenUi.optionsFile
            ink: "#FFFFFF"
            opacity: lockScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
        }

        // Durum satırı: tüm satır tıklanabilir hızlı ayarlar düğmesidir
        Ro.RoQuickSettings {
            id: statusRow
            x: lockScreenUi.statusRowX()
            y: lockScreenUi.statusRowY()
            userFile: lockScreenUi.optionsFile
            wallpaperItem: wallpaperFader.source
            opacity: lockScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
        }

        // Pil en alt satırda, alt çubuğun sağ ucunda; yüzde simgenin solunda
        Ro.RoBattery {
            id: battery
            vertical: roOptions.batteryStyle === "vertical"
            labelFirst: true
            showLabel: roOptions.showBatteryPercentage
            pillScale: 0.75
            // KDE'deki gibi sağ alt köşeye yapışık
            anchors.right: parent.right
            anchors.rightMargin: footer.anchors.margins * 2
            anchors.verticalCenter: footer.verticalCenter
            opacity: lockScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
        }


        // Power menu button bottom-right (Ro style)
        Ro.RoPowerMenu {
            id: actionButtons
            diameter: 40
            iconSize: 20
            opacity: lockScreenRoot.uiVisible ? 1 : 0
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.longDuration } }
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.bottom: footer.top
            anchors.bottomMargin: 12

            // Sıra: kullanıcı değiştir, uyku, hazırda beklet, yeniden başlat, kapat (güç düğmesinden sola doğru)
            entries: [
                {
                    visible: sessionManagement.canSwitchUser,
                    icon: "system-switch-user",
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Switch &User").replace("&", ""),
                    action: () => lockScreenUi.doSwitchUser()
                },
                {
                    visible: sessionManagement.canSuspend,
                    icon: "system-suspend",
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "Slee&p").replace("&", ""),
                    action: () => lockScreenUi.doSuspend()
                },
                {
                    visible: sessionManagement.canHibernate,
                    icon: "system-suspend-hibernate",
                    text: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button", "&Hibernate").replace("&", ""),
                    action: () => lockScreenUi.doHibernate()
                },
                {
                    visible: sessionManagement.canReboot,
                    icon: "system-reboot",
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "&Restart").replace("&", ""),
                    confirm: { now: i18nd("plasma_shell_org.kde.plasma.desktop", "&Restart Now").replace("&", ""), countdown: n => i18ndp("plasma_shell_org.kde.plasma.desktop", "Restarting in 1 second", "Restarting in %1 seconds", n) },
                    action: () => sessionManagement.requestReboot(SessionManagement.ConfirmationMode.Skip)
                },
                {
                    visible: sessionManagement.canShutdown,
                    icon: "system-shutdown",
                    text: i18nd("plasma_shell_org.kde.plasma.desktop", "&Shut Down").replace("&", ""),
                    confirm: { now: i18nd("plasma_shell_org.kde.plasma.desktop", "&Shut Down Now").replace("&", ""), countdown: n => i18ndp("plasma_shell_org.kde.plasma.desktop", "Shutting down in 1 second", "Shutting down in %1 seconds", n) },
                    action: () => sessionManagement.requestShutdown(SessionManagement.ConfirmationMode.Skip)
                }
            ]
        }
    }
}
