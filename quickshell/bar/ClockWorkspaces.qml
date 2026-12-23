import QtQuick

Row {
    id: root

    required property var theme

    property bool showDate: false
    property bool accentTime: false
    property bool showWorkspaces: true
    property var now: new Date()

    property string hourText: Qt.formatTime(new Date(), "HH")
    property string minuteText: Qt.formatTime(new Date(), "mm")

    spacing: 8

    function monthShort() {
        var name = root.theme.monthNames[root.now.getMonth()]
        return root.theme.language === "vi" ? name : name.substring(0, 3)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var current = new Date()
            root.now = current
            root.hourText = Qt.formatTime(current, "HH")
            root.minuteText = Qt.formatTime(current, "mm")
        }
    }

    // Giờ HH:MM đứng liền nhau, trước dãy workspace.
    Row {
        id: timeRow
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.hourText
            color: root.accentTime ? root.theme.colTeal : root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: 13
            font.bold: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ":"
            color: root.accentTime ? root.theme.colTeal : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 13
            font.bold: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.minuteText
            color: root.theme.colTeal
            font.family: root.theme.fontFamily
            font.pixelSize: 13
            font.bold: true
        }
    }

    // Ngày thứ + ngày tháng kiểu mẫu bar 1 (Wednesday / 9 Dec).
    Column {
        visible: root.showDate
        anchors.verticalCenter: parent.verticalCenter
        spacing: -1

        Text {
            text: root.theme.weekdayLong[root.now.getDay()]
            color: root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: 8
            font.bold: true
        }

        Text {
            text: root.now.getDate() + " " + root.monthShort()
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 8
        }
    }

    WorkspacePills {
        visible: root.showWorkspaces
        theme: root.theme
        anchors.verticalCenter: parent.verticalCenter
    }
}
