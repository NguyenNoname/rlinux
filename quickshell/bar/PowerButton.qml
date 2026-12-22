import QtQuick

// Nút nguồn cuối bar: mở Control Center (trang hệ thống có sẵn các nút nguồn).
Item {
    id: root

    required property var theme
    required property var cc

    width: 18
    height: 18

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
        color: powerArea.containsMouse ? root.theme.colRed : root.theme.colMuted
        font.family: root.theme.fontFamily
        font.pixelSize: 12
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: powerArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.cc.open()
    }
}
