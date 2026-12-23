import QtQuick

// Layout bar full-width (mẫu 2):
// workspace + giờ/ngày | cava · thời tiết | media | stats | status · nguồn.
// Gom toàn bộ thành 1 dải căn giữa với khoảng cách đều tay, thay vì kéo giãn
// 3 cụm ra 2 mép làm bar bị lỏng trên màn rộng.
Item {
    id: root

    required property var theme
    required property var cc
    required property var notifManager

    readonly property color separatorColor: root.theme.mixColor(
        root.theme.colBorder, root.theme.colFg, 0.10)

    // Tổng bề rộng các module (không tính khoảng cách) để chia khoảng cách
    // đều tay trên toàn bộ chiều ngang bar — lấp đầy bar mà không thành 3 cụm lỏng.
    readonly property real stripContentW: {
        var total = 0
        for (var i = 0; i < strip.children.length; i++) {
            var c = strip.children[i]
            if (c && c.visible !== false)
                total += c.width
        }
        return total
    }
    readonly property int stripCount: {
        var n = 0
        for (var i = 0; i < strip.children.length; i++) {
            var c = strip.children[i]
            if (c && c.visible !== false)
                n += 1
        }
        return n
    }

    component Sep: Rectangle {
        width: 1
        height: Math.max(12, Math.round(root.theme.barH * 0.42))
        radius: 1
        color: root.separatorColor
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        id: strip

        anchors.centerIn: parent
        spacing: Math.max(10, Math.min(72,
            (root.width - 36 - root.stripContentW)
                / Math.max(1, root.stripCount - 1)))
        transformOrigin: Item.Center
        // Màn hẹp hoặc quá nhiều workspace: thu nhẹ cả dải để không tràn bar.
        scale: Math.min(1, (root.width - 8) / Math.max(1, implicitWidth))

        WorkspacePills {
            theme: root.theme
            numbered: true
            anchors.verticalCenter: parent.verticalCenter
        }

        ClockWorkspaces {
            theme: root.theme
            showDate: true
            accentTime: true
            showWorkspaces: false
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        CavaVisualizer {
            theme: root.theme
            anchors.verticalCenter: parent.verticalCenter
        }

        BarWeather {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        BarMedia {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        BarStats {
            theme: root.theme
            anchors.verticalCenter: parent.verticalCenter
        }

        Sep {}

        IslandStatus {
            theme: root.theme
            cc: root.cc
            notifManager: root.notifManager
            anchors.verticalCenter: parent.verticalCenter
        }

        PowerButton {
            theme: root.theme
            cc: root.cc
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
