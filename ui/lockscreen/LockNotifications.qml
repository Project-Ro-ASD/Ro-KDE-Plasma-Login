// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

pragma Singleton

import QtQuick
import org.kde.notificationmanager as NM

// Tek bildirim modeli, kilit süreci kapanana kadar yaşar. Ekran uykudan dönünce yeniden kurulur ve ekranın
// QML'i silinir; model de silinirse KDE'nin D-Bus dinleyicisi geride kalır ve sonraki bildirim kilidi çökertir
// (WatchedNotificationsModel yıkıcısı Private'ı silmiyor, Plasma 6.8.4).
QtObject {
    readonly property NM.WatchedNotificationsModel model: NM.WatchedNotificationsModel {}
}
