import QtQuick

// Layout đảo bar gọn (mẫu 1): menu · tìm kiếm · giờ + ngày · workspace dots · status.
Row {
    id: root

    required property var theme
    required property var launcher
    required property var cc
    required property var notifManager
    required property var settingsMenu

    spacing: root.theme.expressiveStyle ? 9 : 8

    LauncherButton {
        theme: root.theme
        launcher: root.launcher
        glyph: "󰍜"
        anchors.verticalCenter: parent.verticalCenter
    }

    BarSearchButton {
        theme: root.theme
        launcher: root.launcher
        anchors.verticalCenter: parent.verticalCenter
    }

    ClockWorkspaces {
        theme: root.theme
        showDate: true
        accentTime: true
        anchors.verticalCenter: parent.verticalCenter
    }

    IslandStatus {
        theme: root.theme
        cc: root.cc
        notifManager: root.notifManager
        settingsMenu: root.settingsMenu
        anchors.verticalCenter: parent.verticalCenter
    }

    PowerButton {
        theme: root.theme
        cc: root.cc
        anchors.verticalCenter: parent.verticalCenter
    }
}
