import QtQuick

Item {
    id: root

    required property var theme

    property bool compact: false
    property color bgColor: theme.barBg
    property color softColor: theme.colSoft
    property color fgColor: theme.colFg
    property color mutedColor: theme.colMuted
    property color borderColor: theme.colBorder
    property color accentColor: theme.accent

    readonly property real unit: compact ? 0.58 : 1.0
    readonly property int barRadius: root.theme.expressiveStyle
        ? (compact ? 8 : 16)
        : (compact ? 7 : 9)

    implicitHeight: compact ? 24 : 38
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: root.barRadius
        color: root.bgColor
        border.width: 1
        border.color: root.borderColor
        clip: true

        Row {
            anchors.left: parent.left
            anchors.leftMargin: root.compact ? 7 : 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.compact ? 3 : 5

            Rectangle {
                width: Math.round(26 * root.unit)
                height: Math.round(12 * root.unit)
                radius: height / 2
                color: root.accentColor
            }

            Rectangle {
                width: Math.round(12 * root.unit)
                height: Math.round(12 * root.unit)
                radius: height / 2
                color: root.softColor
                border.width: 1
                border.color: root.borderColor
            }

            Rectangle {
                width: Math.round(18 * root.unit)
                height: Math.round(12 * root.unit)
                radius: height / 2
                color: root.softColor
                border.width: 1
                border.color: root.borderColor
            }

            Rectangle {
                visible: !root.compact
                width: 22
                height: 12
                radius: 6
                color: "transparent"
            }
        }

        Row {
            visible: !root.compact
            anchors.centerIn: parent
            spacing: 7

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatTime(new Date(), "HH:mm")
                color: root.fgColor
                font.family: root.theme.fontFamily
                font.pixelSize: 11
                font.bold: true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(new Date(), "ddd d")
                color: root.mutedColor
                font.family: root.theme.fontFamily
                font.pixelSize: 9
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.compact ? 7 : 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.compact ? 3 : 7

            Text {
                text: "󰕾"
                color: root.mutedColor
                font.family: root.theme.fontFamily
                font.pixelSize: root.compact ? 8 : 11
            }

            Text {
                visible: !root.compact
                text: "󰂯"
                color: root.mutedColor
                font.family: root.theme.fontFamily
                font.pixelSize: 11
            }

            Text {
                text: "󰁹"
                color: root.fgColor
                font.family: root.theme.fontFamily
                font.pixelSize: root.compact ? 8 : 11
            }

            Rectangle {
                visible: !root.compact
                width: 18
                height: 18
                radius: 6
                color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.16)

                Text {
                    anchors.centerIn: parent
                    text: "󰒓"
                    color: root.accentColor
                    font.family: root.theme.fontFamily
                    font.pixelSize: 9
                }
            }
        }
    }
}
