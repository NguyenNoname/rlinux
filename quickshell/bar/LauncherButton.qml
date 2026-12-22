import QtQuick

Item {
    id: root

    required property var theme
    required property var launcher

    property string glyph: ""

    width: 22
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: root.theme.expressiveStyle ? 11 : 6
        color: archMouse.containsMouse
            ? (root.theme.expressiveStyle
                ? Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                    root.theme.accent.b, 0.18)
                : root.theme.colHover)
            : "transparent"
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: archMouse.containsMouse ? root.theme.colBlue : root.theme.colTeal
        font.family: root.theme.fontFamily
        font.pixelSize: 16
        Behavior on color { ColorAnimation { duration: 130 } }
    }

    MouseArea {
        id: archMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.launcher.toggle()
    }
}
