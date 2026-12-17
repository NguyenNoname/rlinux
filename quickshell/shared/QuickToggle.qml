import QtQuick

Rectangle {
    id: root

    required property var theme
    required property string label
    required property string icon
    required property bool active
    required property color accentColor

    signal toggled()

    implicitHeight: 46
    radius: theme.radiusMd
    color: active ? theme.colHover : theme.colSoft
    border.width: active ? 1 : (area.containsMouse ? 1 : 0)
    border.color: active ? accentColor : theme.colBorder

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }

    Row {
        anchors.centerIn: parent
        spacing: root.theme.gapSm

        Text {
            text: root.icon
            color: root.active ? root.accentColor : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 14
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Text {
            text: root.label
            color: root.active ? root.theme.colFg : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsMd
            font.bold: true
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
