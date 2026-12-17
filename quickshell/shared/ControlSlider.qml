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
        height: 20
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 10
            radius: 5
            color: root.theme.colBg

            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, root.valuePct)) / 100
                height: parent.height
                radius: 5
                color: root.fillColor

                Behavior on width {
                    NumberAnimation { duration: 80 }
                }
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
