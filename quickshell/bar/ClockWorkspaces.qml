import Quickshell.Hyprland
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

    readonly property int focusedId: Hyprland.focusedWorkspace?.id ?? 0

    readonly property int highestExisting: {
        var hi = 2
        var src = Hyprland.workspaces?.values ?? Hyprland.workspaces ?? []
        for (var i = 0; i < src.length; i++)
            hi = Math.max(hi, src[i]?.id ?? -1)
        return hi
    }

    // Luôn hiện workspace 1 & 2. Khi lên workspace N (3+), hiện đủ 1..N
    // để nút N nằm đúng vị trí thứ N. Khi lùi về workspace thấp hơn,
    // workspace trống đã bị Hyprland xoá nên các nút phía sau tự ẩn.
    // Workspace nào còn app thì vẫn tồn tại, nút vẫn được giữ.
    readonly property int visibleCount: Math.min(16,
        Math.max(2, highestExisting, focusedId))

    readonly property var workspaceIds: {
        var out = []
        for (var i = 1; i <= visibleCount; i++)
            out.push(i)
        return out
    }

    readonly property int idleW: 12
    readonly property int hoverW: 18
    readonly property int activeW: 26
    readonly property int itemGap: 5

    // Rộng cố định theo số workspace đang hiện, dư 6px cho hover,
    // để đổi workspace không làm pill của bar co giãn.
    readonly property int wsRowW: activeW + (workspaceIds.length - 1) * (itemGap + idleW)
        + (hoverW - idleW)

    spacing: 8

    function focusWorkspace(id) {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
        else
            Hyprland.dispatch("workspace " + id)
    }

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

    Row {
        id: wsRow

        visible: root.showWorkspaces
        width: root.wsRowW
        spacing: root.itemGap
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: root.workspaceIds

            delegate: Item {
                id: ws

                required property int modelData
                readonly property bool act: root.focusedId === modelData

                width: act ? root.activeW : (wsArea.containsMouse ? root.hoverW : root.idleW)
                height: 22

                Behavior on width {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutQuint
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: root.theme.expressiveStyle
                        ? (ws.act ? 14 : 9)
                        : 12
                    radius: height / 2
                    color: ws.act
                        ? root.theme.colTeal
                        : (wsArea.containsMouse ? root.theme.colHover : root.theme.colSoft)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on height {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutQuint
                        }
                    }
                }

                MouseArea {
                    id: wsArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.focusWorkspace(ws.modelData)
                }
            }
        }
    }
}
