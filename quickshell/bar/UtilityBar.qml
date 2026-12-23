import QtQuick

// Layout bar gọn (mẫu 2):
// workspace + giờ/ngày | cava · thời tiết | media | stats | status · nguồn.
// Gom toàn bộ thành 1 dải căn giữa, bề rộng vừa đủ nội dung + khe hở đều tay
// (không kéo dài hết màn hình), pill nằm giữa như một thanh gọn.
Item {
    id: root

    required property var theme
    required property var cc
    required property var notifManager

    readonly property color separatorColor: root.theme.mixColor(
        root.theme.colBorder, root.theme.colFg, 0.10)

    // Tổng bề rộng các module (không tính khoảng cách) để chia khoảng cách
    // đều tay trên toàn bộ chiều ngang bar.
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

    // Bề rộng gọn lý tưởng: vừa đủ nội dung + khe hở đều 16px + đệm 2 bên.
    // Bar.qml dùng giá trị này để pill không kéo dài hết màn hình.
    readonly property real idealWidth: stripContentW
        + Math.max(0, stripCount - 1) * 16 + 36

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
        spacing: Math.max(10, Math.min(48,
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

        // Bấm vào cava mở thẳng trang Visualizer trong CC.
        Item {
            width: cava.width
            height: cava.height
            anchors.verticalCenter: parent.verticalCenter

            CavaVisualizer {
                id: cava
                theme: root.theme
                anchors.centerIn: parent
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cc.openDetail("visualizer")
            }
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
            cc: root.cc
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
