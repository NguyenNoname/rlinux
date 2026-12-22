import QtQuick

// Thời tiết gọn ở giữa bar utility (mẫu 2): icon + nhiệt độ + tên thành phố.
Item {
    id: root

    required property var theme
    required property var cc

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function conditionGlyph() {
        var cond = String(root.cc.weatherCond || "").toLowerCase()
        if (cond.indexOf("rain") >= 0 || cond.indexOf("mưa") >= 0)
            return "󰖗"
        if (cond.indexOf("snow") >= 0 || cond.indexOf("tuyết") >= 0)
            return "󰖘"
        if (cond.indexOf("storm") >= 0 || cond.indexOf("thunder") >= 0
                || cond.indexOf("dông") >= 0)
            return "󰙾"
        if (cond.indexOf("clear") >= 0 || cond.indexOf("sun") >= 0
                || cond.indexOf("nắng") >= 0 || cond.indexOf("quang") >= 0)
            return "󰖙"
        if (cond.indexOf("fog") >= 0 || cond.indexOf("mist") >= 0
                || cond.indexOf("sương") >= 0)
            return "󰖑"
        return "󰖐"
    }

    Row {
        id: row
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.conditionGlyph()
            color: root.theme.colBlue
            font.family: root.theme.fontFamily
            font.pixelSize: 13
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ("" + root.cc.weatherTemp).replace("°C", "°")
            color: root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsMd
            font.bold: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 96)
            elide: Text.ElideRight
            text: root.cc.weatherCity
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsXs
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.cc.open()
    }
}
