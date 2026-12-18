// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import org.kde.kirigami as Kirigami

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

    Kirigami.ShadowedTexture {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        visible: false
        source: Image {
            id: image
            anchors.fill: parent
            visible: false
            source: root._url
            sourceSize: Qt.size(root.width * 2, root.height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        visible: image.status === Image.Ready
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.save();
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, Math.min(width, height) / 2, 0, Math.PI * 2);
            ctx.closePath();
            ctx.clip();

            const iw = image.implicitWidth > 0 ? image.implicitWidth : width;
            const ih = image.implicitHeight > 0 ? image.implicitHeight : height;
            const scale = Math.max(width / iw, height / ih);
            const sw = width / scale;
            const sh = height / scale;
            const sx = (iw - sw) / 2;
            const sy = (ih - sh) / 2;
            ctx.drawImage(root._url, sx, sy, sw, sh, 0, 0, width, height);
            ctx.restore();
        }
        Connections {
            target: image
            function onStatusChanged() { canvas.requestPaint(); }
        }
    }
}
