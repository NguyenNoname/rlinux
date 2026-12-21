import QtQuick

Row {
    id: root

    required property var theme
    required property string icon
    required property color iconColor
    required property color fillColor
    required property color valueColor
    required property int valuePct
    required property string valueText
    property int minPct: 0

    signal iconClicked()
    signal valueSelected(int pct)

    width: parent.width
    spacing: 10

    Text {
        width: 20
        text: root.icon
        color: root.iconColor
        font.family: root.theme.fontFamily
        font.pixelSize: 14
        anchors.verticalCenter: parent.verticalCenter

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    Item {
        width: parent.width - 74
        height: root.theme.expressiveStyle ? 22 : 20
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            id: track

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: root.theme.expressiveStyle ? 14 : 10
            radius: height / 2
            color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colBg

            Rectangle {
                id: fill

                width: parent.width * Math.max(0, Math.min(100, root.valuePct)) / 100
                height: parent.height
                radius: height / 2
                color: root.fillColor

                Behavior on width {
                    NumberAnimation { duration: 80 }
                }
            }

            // Nút kéo kiểu Expressive (chỉ có ở style giống video).
            Rectangle {
                visible: root.theme.expressiveStyle
                width: 16
                height: 16
                radius: 8
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(track.width - width,
                    fill.width - width / 2))
                color: root.theme.colFg
                border.width: 2
                border.color: root.theme.colBg
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            function updateFromX(mx) {
                var pct = Math.max(root.minPct, Math.min(100, Math.round((mx / width) * 100)))
                root.valueSelected(pct)
            }

            onPressed: function(mouse) { updateFromX(mouse.x) }
            onPositionChanged: function(mouse) {
                if (pressed) updateFromX(mouse.x)
            }
        }
    }

    Text {
        width: 34
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        color: root.valueColor
        font.family: root.theme.fontFamily
        font.pixelSize: root.theme.fsMd
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
    }
}
