import Quickshell.Hyprland
import QtQuick

// Nút workspace dùng chung cho các kiểu bar.
// - dạng chấm (old / island): chấm nhỏ, workspace đang focus giãn thành pill.
// - numbered (utility): ô vuông bo góc có số workspace, giống kiểu ô ngày mẫu 2.
Row {
    id: root

    required property var theme
    property bool numbered: false
    property bool large: false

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

    readonly property int idleW: root.large ? 14 : 12
    readonly property int hoverW: root.large ? 22 : 18
    readonly property int activeW: root.large ? 34 : 26
    readonly property int itemGap: root.large ? 6 : 5
    readonly property int rowH: root.large ? 26 : 22
    readonly property int tile: root.large
        ? Math.max(22, Math.min(26, root.theme.barH - 10))
        : Math.max(18, Math.min(22, root.theme.barH - 14))

    // Rộng cố định theo số workspace đang hiện, dư 6px cho hover ở dạng chấm,
    // để đổi workspace không làm pill của bar co giãn.
    readonly property int wsRowW: root.numbered
        ? root.workspaceIds.length * root.tile
            + Math.max(0, root.workspaceIds.length - 1) * root.itemGap
        : root.activeW + (root.workspaceIds.length - 1) * (root.itemGap + root.idleW)
            + (root.hoverW - root.idleW)

    width: root.wsRowW
    height: root.numbered ? root.tile : root.rowH
    spacing: root.itemGap

    function focusWorkspace(id) {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
        else
            Hyprland.dispatch("workspace " + id)
    }

    Repeater {
        model: root.workspaceIds

        delegate: Item {
            id: ws

            required property int modelData
            readonly property bool act: root.focusedId === modelData

            width: root.numbered
                ? root.tile
                : (ws.act ? root.activeW : (wsArea.containsMouse ? root.hoverW : root.idleW))
            height: root.numbered ? root.tile : root.rowH
            transformOrigin: Item.Center
            scale: wsArea.pressed ? 0.92 : 1

            Behavior on width {
                enabled: !root.numbered
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutQuint
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }

            // Dạng numbered (bar utility): chip số nhỏ, gọn; chỉ chip đang
            // focus mới tô accent, chip thường chìm nhẹ vào nền bar.
            Rectangle {
                visible: root.numbered
                anchors.centerIn: parent
                width: root.tile
                height: root.tile
                radius: Math.max(6, Math.round(root.tile * 0.34))
                color: ws.act
                    ? root.theme.accent
                    : root.theme.mixColor(root.theme.colSoft, root.theme.colBg,
                        wsArea.containsMouse ? 0.15 : 0.42)
                border.width: wsArea.containsMouse && !ws.act ? 1 : 0
                border.color: root.theme.mixColor(root.theme.colBorder,
                    root.theme.accent, 0.25)

                Behavior on color { ColorAnimation { duration: 130 } }

                Text {
                    anchors.centerIn: parent
                    text: ws.modelData
                    color: ws.act ? root.theme.onAccent : root.theme.colFg
                    opacity: ws.act || wsArea.containsMouse ? 1 : 0.62
                    font.family: root.theme.fontFamily
                    font.pixelSize: Math.max(8, Math.round(root.tile * 0.42))
                    font.bold: true
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
            }

            // Dạng chấm (bar cũ / island).
            Rectangle {
                visible: !root.numbered
                anchors.centerIn: parent
                width: parent.width
                height: root.large
                    ? (ws.act ? 16 : 10)
                    : (root.theme.expressiveStyle ? (ws.act ? 14 : 9) : 12)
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
