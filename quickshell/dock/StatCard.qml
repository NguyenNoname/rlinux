import QtQuick

// Một dòng thống kê gọn: icon + nhãn + giá trị, thanh tiến trình và dòng phụ.
Rectangle {
    id: root

    required property var theme
    required property string icon
    required property string label
    required property string value
    required property string detail
    required property real pct
    required property color accent

    implicitHeight: theme.expressiveStyle ? 62 : 60
    height: implicitHeight
    radius: theme.radiusCard
    color: theme.colSoft
    border.width: theme.expressiveStyle ? 0 : 1
    border.color: theme.colBorder

    Column {
        anchors.fill: parent
        anchors.margins: theme.expressiveStyle ? 10 : 9
        spacing: 4

        Item {
            width: parent.width
            height: root.theme.expressiveStyle ? 20 : 16

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                // Chip icon kiểu các tile thống kê trong video (chỉ expressive).
                Rectangle {
                    visible: root.theme.expressiveStyle
                    width: 20
                    height: 20
                    radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.18)

                    Text {
                        anchors.centerIn: parent
                        text: root.icon
                        color: root.accent
                        font.family: root.theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                Text {
                    visible: !root.theme.expressiveStyle
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.icon
                    color: root.accent
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.label
                    color: root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 1.2
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.value
                color: root.theme.colFg
                font.family: root.theme.fontFamily
                font.pixelSize: root.theme.expressiveStyle ? 14 : root.theme.fsMd
                font.bold: true
            }
        }

        Rectangle {
            width: parent.width
            height: root.theme.expressiveStyle ? 6 : 5
            radius: height / 2
            color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colBg

            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, root.pct)) / 100
                height: parent.height
                radius: height / 2
                color: root.accent

                Behavior on width {
                    NumberAnimation {
                        duration: 450
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.detail
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
        }
    }
}
