import QtQuick

// Cụm ngày tháng bên trái bar utility (mẫu 2):
// 3 ô ngày hôm nay / mai / mốt, kèm tên thứ và tháng.
Row {
    id: root

    required property var theme
    property var cc: null

    property var now: new Date()
    property int dayCount: 3

    spacing: 8

    readonly property int tile: Math.max(20, Math.min(30, root.theme.barH - 14))

    function weekdayLabel(date) {
        return root.theme.weekdayLong[date.getDay()]
    }

    function monthLabel(date) {
        return root.theme.monthNames[date.getMonth()]
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: root.dayCount

            delegate: Rectangle {
                id: tileCell

                required property int index

                readonly property var date: new Date(root.now.getFullYear(),
                    root.now.getMonth(), root.now.getDate() + index)
                readonly property bool today: index === 0

                width: root.tile
                height: root.tile
                radius: Math.round(root.tile * 0.32)
                color: today
                    ? root.theme.accent
                    : root.theme.mixColor(root.theme.colSoft, root.theme.accent,
                        tileArea.containsMouse ? 0.16 : 0.06)
                border.width: today ? 0 : 1
                border.color: root.theme.colBorder

                Behavior on color { ColorAnimation { duration: 130 } }

                Text {
                    anchors.centerIn: parent
                    text: tileCell.date.getDate()
                    color: tileCell.today
                        ? root.theme.onAccent
                        : root.theme.colFg
                    font.family: root.theme.fontFamily
                    font.pixelSize: Math.max(9, Math.round(root.tile * 0.42))
                    font.bold: true
                }

                MouseArea {
                    id: tileArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.cc) root.cc.open()
                }
            }
        }
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            text: root.weekdayLabel(root.now)
            color: root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsXs
            font.bold: true
        }

        Text {
            text: root.now.getDate() + " " + root.monthLabel(root.now)
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
}
