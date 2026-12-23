import QtQuick

Rectangle {
    id: root

    required property var theme
    required property string label
    required property string icon
    required property bool active
    required property color accentColor

    // Chỉ dùng ở style expressive: dòng trạng thái (SSID, %, On/Off…) và mũi tên mở.
    property string subLabel: ""
    property bool showChevron: true
    property int labelFontSize: 0

    signal toggled()
    // Bấm mũi tên bên phải để mở trang chi tiết (chỉ style expressive).
    signal expanded()

    readonly property bool exp: theme.expressiveStyle
    readonly property bool darkExp: theme.expressiveDark

    // Bảng màu pill theo video nhưng theo accent đang chọn (khớp bar):
    // - bật: nền accent, chip tròn accent pha tối, chữ tương phản.
    // - tắt: nền xám-xanh trung tính, chip accent nhạt hơn.
    readonly property color expOnFill: theme.expAccentFill
    readonly property color expOnChip: theme.expAccentChip
    readonly property color expOnInk: theme.expAccentInk
    readonly property color expOffFill: theme.mixColor(theme.colRaised,
        Qt.rgba(1, 1, 1, 1), 0.08)
    readonly property color expOffChip: theme.mixColor(theme.colRaised,
        theme.accent, 0.22)

    // Màu chữ/icon trên nền pill ở style expressive.
    readonly property color ink: exp && active ? expOnInk : theme.colFg
    readonly property real chipSize: Math.max(24, Math.min(34, height - 14))
    readonly property int labelSize: labelFontSize > 0
        ? labelFontSize
        : (height >= 50 ? theme.fsMd : (exp ? 9 : theme.fsSm))

    implicitHeight: 46
    // Expressive: pill bo tròn hoàn toàn, không viền.
    radius: exp ? height / 2 : theme.radiusMd
    color: root.active
        ? (exp ? expOnFill : theme.colHover)
        : (exp ? expOffFill : theme.colSoft)
    border.width: exp ? 0 : (active || area.containsMouse || theme.blackMode ? 1 : 0)
    border.color: active ? accentColor : theme.colBorder

    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on border.color { ColorAnimation { duration: 140 } }

    // Phản hồi nhẹ khi rê / bấm pill (chỉ ở giao diện expressive dạng pill bo tròn).
    transformOrigin: Item.Center
    scale: exp ? (area.pressed ? 0.97 : (area.containsMouse ? 1.015 : 1)) : 1
    Behavior on scale {
        NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
    }

    // ── Classic: icon + label căn giữa như cũ ──────────────────────────
    Row {
        visible: !root.exp
        anchors.centerIn: parent
        spacing: root.theme.gapSm

        Text {
            text: root.icon
            color: root.active ? root.accentColor : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 14
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Text {
            text: root.label
            color: root.active ? root.theme.colFg : root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: root.theme.fsMd
            font.bold: true
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    // ── Expressive: chip tròn + nhãn + trạng thái (giống video) ────────
    Item {
        visible: root.exp
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 8

        Rectangle {
            id: chip
            width: root.chipSize
            height: root.chipSize
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: root.active ? root.expOnChip : root.expOffChip

            Behavior on color { ColorAnimation { duration: 140 } }

            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? root.theme.onColor(root.expOnChip) : root.theme.colFg
                font.family: root.theme.fontFamily
                font.pixelSize: root.height >= 50 ? 15 : 14
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }

        Text {
            id: chevron
            visible: root.showChevron
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "›"
            color: root.active ? root.ink : root.theme.colMuted
            opacity: root.active ? 0.80 : 0.60
            font.family: root.theme.fontFamily
            font.pixelSize: 16
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            x: chip.width + 5
            width: parent.width - x - (chevron.visible ? 10 : 0)
            spacing: 0

            Text {
                width: parent.width
                text: root.label
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: root.ink
                font.family: root.theme.fontFamily
                font.pixelSize: root.labelSize
                font.bold: true
                lineHeight: 0.95
                Behavior on color { ColorAnimation { duration: 140 } }
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.subLabel !== ""
                    ? root.subLabel
                    : (root.active ? root.theme.tr("on") : root.theme.tr("off"))
                color: root.active ? root.ink : root.theme.colMuted
                opacity: root.active ? 0.72 : 1
                font.family: root.theme.fontFamily
                font.pixelSize: root.height >= 50 ? 9 : 8
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    // Vùng bấm riêng cho mũi tên mở chi tiết — nằm trên MouseArea chính
    // nên chỉ chiếm 18px bên phải, phần còn lại vẫn bật/tắt như cũ.
    MouseArea {
        visible: root.exp && root.showChevron
        width: 18
        height: parent.height
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded()
    }
}
