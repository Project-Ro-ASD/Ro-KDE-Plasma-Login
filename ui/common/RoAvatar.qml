// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.kirigami as Kirigami
// Gölgelendirici dosyası bu modülün kaynaklarında
import org.kde.breeze.components as Breeze

// Yuvarlak avatar: resim varsa resim, yoksa vurgu zemininde baş harfler.
Rectangle {
    id: root

    property string name
    property string source
    // KDE'nin varsayılan yüz simgesi yerine baş harfler gösterilir; yerel yollar URL'ye çevrilir
    readonly property string _url: source.length === 0 || source.indexOf("/plasma/login/.face.icon") !== -1
        ? "" : (source.charAt(0) === "/" ? "file://" + source : source)
    property color fill: Kirigami.Theme.highlightColor

    readonly property string initials: {
        const parts = name.trim().split(/\s+/).filter(p => p.length > 0);
        if (parts.length === 0) {
            return "";
        }
        const first = parts[0].charAt(0);
        const last = parts.length > 1 ? parts[parts.length - 1].charAt(0) : "";
        return (first + last).toLocaleUpperCase(Qt.locale());
    }

    radius: width / 2
    color: image.status === Image.Ready ? "transparent" : fill

    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready && root.initials.length > 0
        text: root.initials
        color: Kirigami.ColorUtils.brightnessForColor(root.fill) === Kirigami.ColorUtils.Light ? "#0F1A33" : "#FFFFFF"
        font.family: "Inter"
        font.weight: Font.DemiBold
        font.pixelSize: Math.round(root.width * 0.36)
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: root.width * 0.55
        height: width
        visible: image.status !== Image.Ready && root.initials.length === 0
        source: "user-identity"
        color: "#FFFFFF"
        isMask: true
    }

    // Resim, stok Breeze giriş ekranının avatar gölgelendiricisiyle yuvarlak kırpılır.
    // (ShadowedTexture'a sahnede olmayan bir Image verilince gerçek giriş ekranında hiçbir şey çizilmiyordu.)
    Item {
        id: imageSource
        anchors.fill: parent
        visible: image.status === Image.Ready

        Image {
            id: image
            anchors.fill: parent
            source: root._url
            sourceSize: Qt.size(root.width * Screen.devicePixelRatio, root.height * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
        }
    }

    ShaderEffect {
        anchors.fill: parent
        visible: image.status === Image.Ready
        supportsAtlasTextures: true

        readonly property Item source: ShaderEffectSource {
            sourceItem: imageSource
            // Yazılım çizicide gölgelendirici çalışmaz; resim kare de olsa görünsün
            hideSource: root.GraphicsInfo.api !== GraphicsInfo.Software
            live: true
        }

        readonly property color colorBorder: "transparent"

        fragmentShader: "qrc:/qt/qml/org/kde/breeze/components/shaders/UserDelegate.frag.qsb"
    }
}
