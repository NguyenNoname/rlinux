import QtQuick

// Thanh trượt chỉnh chiều cao bar (px). Kéo để đổi, thả để chốt.
Item {
    id: root

    required property var theme
    property int value: 40
    property int from: 30
    property int to: 64

    property bool dragging: false
    property int dragValue: 40

    readonly property real margin: 8
    readonly property real knobSize: 16
    readonly property real usable: Math.max(1, width - 2 * margin)
    readonly property int shown: dragging ? dragValue : value
    readonly property real ratio: Math.max(0, Math.min(1,
        (shown - from) / Math.max(1, to - from)))

    signal moved(int px)
    signal committed(int px)

    implicitHeight: 30

    Rectangle {
        x: root.margin
        anchors.verticalCenter: parent.verticalCenter
        width: root.usable
        height: 6
        radius: 3
        color: root.theme.colWell

        Rectangle {
            width: parent.width * root.ratio
            height: parent.height
            radius: parent.radius
            color: root.theme.accent
            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
        }
    }

    Rectangle {
        x: root.margin + root.usable * root.ratio - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.knobSize
        height: root.knobSize
        radius: width / 2
        color: root.theme.accent
        border.width: 2
        border.color: root.theme.colSoft
        scale: sliderArea.pressed ? 1.12 : 1.0
        Behavior on scale { NumberAnimation { duration: 100 } }
    }

    function valueAt(px) {
        var r = Math.max(0, Math.min(1, (px - root.margin) / root.usable))
        return Math.round(root.from + r * (root.to - root.from))
    }

    function update(px) {
        var v = valueAt(px)
        if (v !== root.dragValue) {
            root.dragValue = v
            root.moved(v)
        }
    }

    MouseArea {
        id: sliderArea
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        onPressed: function(mouse) {
            root.dragging = true
            root.dragValue = Math.round(root.value)
            root.update(mouse.x)
        }

        onPositionChanged: function(mouse) {
            if (pressed)
                root.update(mouse.x)
        }

        onReleased: {
            root.dragging = false
            root.committed(root.dragValue)
        }

        onCanceled: {
            root.dragging = false
            root.committed(root.dragValue)
        }
    }
}
