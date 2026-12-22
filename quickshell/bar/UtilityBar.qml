import QtQuick

// Layout bar full-width (mẫu 2):
// trái: ô ngày + cava · giữa: thời tiết + media · phải: stats + status + nguồn.
Item {
    id: root

    required property var theme
    required property var cc
    required property var notifManager
    required property var settingsMenu

    readonly property color separatorColor: root.theme.mixColor(
        root.theme.colBorder, root.theme.colFg, 0.10)

    component Sep: Rectangle {
        width: 1
        height: Math.max(12, Math.round(root.theme.barH * 0.42))
        radius: 1
        color: root.separatorColor
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        BarDateTiles {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        CavaVisualizer {
            theme: root.theme
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        BarWeather {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        BarMedia {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        BarStats {
            theme: root.theme
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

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
}
