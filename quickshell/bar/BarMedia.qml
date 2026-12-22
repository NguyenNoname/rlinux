import QtQuick

// Trình phát đang chạy ở giữa bar utility (mẫu 2): icon + tên bài.
// Chuột trái: phát/tạm dừng, chuột phải: mở Control Center.
Item {
    id: root

    required property var theme
    required property var cc

    implicitWidth: Math.min(row.implicitWidth, 176)
    implicitHeight: row.implicitHeight

    readonly property var player: root.cc.activePlayer
    readonly property bool playing: player ? !!player.isPlaying : false

    Row {
        id: row
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.playing ? "󰏤" : "󰐊"
            color: root.player ? root.theme.colTeal : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 12
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 148)
            elide: Text.ElideRight
            text: root.player && root.player.trackTitle
                ? root.player.trackTitle
                : (root.theme.language === "vi" ? "Không phát" : "No media")
            color: root.player ? root.theme.colFg : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsXs
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
                root.cc.open()
                return
            }
            if (root.player && root.player.canTogglePlaying)
                root.player.togglePlaying()
            else
                root.cc.open()
        }
    }
}
