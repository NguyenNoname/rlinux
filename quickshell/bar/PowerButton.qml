import QtQuick

// Nút nguồn cuối bar: mở Control Center (có sẵn các nút nguồn bên trong).
Item {
    id: root

    required property var theme
    required property var cc

    width: 22
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: powerArea.containsMouse
            ? Qt.rgba(root.theme.colRed.r, root.theme.colRed.g,
                root.theme.colRed.b, 0.20)
            : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        anchors.centerIn: parent
        text: "󰐥"
        color: powerArea.containsMouse
            ? root.theme.colRed
            : root.theme.mixColor(root.theme.colFg, root.theme.colMuted, 0.22)
        font.family: root.theme.fontFamily
        font.pixelSize: 13
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: powerArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.cc.openDetail("power")
    }
}
