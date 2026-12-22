import QtQuick

// Nút kính lúp cạnh nút menu trên đảo bar: mở launcher để tìm app.
Item {
    id: root

    required property var theme
    required property var launcher

    width: 22
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: searchArea.containsMouse
            ? Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                root.theme.accent.b, 0.18)
            : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        anchors.centerIn: parent
        text: "󰍉"
        color: searchArea.containsMouse
            ? root.theme.accent
            : root.theme.mixColor(root.theme.colFg, root.theme.colMuted, 0.22)
        font.family: root.theme.fontFamily
        font.pixelSize: 13
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: searchArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.launcher.toggle()
    }
}
