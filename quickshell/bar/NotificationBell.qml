import QtQuick

Item {
    id: root

    required property var theme
    required property var notifManager
    required property var controlCenter

    width: 22
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: root.theme.expressiveStyle ? 11 : 6
        color: (bellArea.containsMouse || root.controlCenter.isOpen)
            ? (root.theme.expressiveStyle
                ? Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                    root.theme.accent.b, 0.20)
                : root.theme.colHover)
            : "transparent"
        border.width: root.theme.expressiveStyle
            ? 0
            : ((root.controlCenter.isOpen || root.notifManager.dndOn) ? 1 : 0)
        border.color: root.notifManager.dndOn
            ? root.theme.colRed
            : root.theme.colTeal
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    Text {
        anchors.centerIn: parent
        text: root.notifManager.dndOn ? "󰂛" : "󰂚"
        color: root.notifManager.dndOn
            ? root.theme.colRed
            : ((root.controlCenter.isOpen || bellArea.containsMouse)
                ? root.theme.colTeal
                : root.theme.colMuted)
        font.family: root.theme.fontFamily
        font.pixelSize: 14
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    // Badge số thông báo
    Rectangle {
        visible: root.notifManager.count > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: -2
        width: 12
        height: 12
        radius: 6
        color: root.theme.colRed

        Text {
            anchors.centerIn: parent
            text: root.notifManager.count > 9 ? "9+" : String(root.notifManager.count)
            color: root.theme.expressiveStyle
                ? root.theme.onColor(root.theme.colRed)
                : root.theme.colBg
            font.family: root.theme.fontFamily
            font.pixelSize: 7
            font.bold: true
        }
    }

    MouseArea {
        id: bellArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton)
                root.controlCenter.openDetail("notifications")
            else if (mouse.button === Qt.RightButton)
                root.notifManager.dndOn = !root.notifManager.dndOn
        }
    }
}
