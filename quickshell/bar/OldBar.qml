import QtQuick

// Bar cũ của user (trước khi thêm 2 mẫu mới):
// launcher · giờ + workspace dots · cava · chuông thông báo.
Row {
    id: root

    required property var theme
    required property var launcher
    required property var cc
    required property var notifManager

    spacing: 9

    LauncherButton {
        theme: root.theme
        launcher: root.launcher
        anchors.verticalCenter: parent.verticalCenter
    }

    ClockWorkspaces {
        theme: root.theme
        anchors.verticalCenter: parent.verticalCenter
    }

    CavaVisualizer {
        theme: root.theme
        anchors.verticalCenter: parent.verticalCenter
    }

    NotificationBell {
        theme: root.theme
        notifManager: root.notifManager
        controlCenter: root.cc
        anchors.verticalCenter: parent.verticalCenter
    }
}
