// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Önizleme duvar kâğıdı: resim varsa resim, yoksa koyu degrade. Yalnız çizim, etkileşim yok.
Item {
    id: root
    property url source: ""

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#16213a" }
            GradientStop { position: 0.55; color: "#0f1626" }
            GradientStop { position: 1.0; color: "#0a0d16" }
        }
    }

    Image {
        anchors.fill: parent
        visible: root.source.toString() !== "" && status === Image.Ready
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
    }
}
