import QtQuick

// Sóng âm nhỏ trong thẻ media của Control Center (style expressive).
Item {
    id: root

    property color color: "#ffffff"
    property bool playing: false
    property real phase: 0
    property int bars: 14

    implicitWidth: bars * 4 - 2
    implicitHeight: 18

    Timer {
        interval: 150
        repeat: true
        running: root.playing && root.visible
        onTriggered: root.phase += 0.42
    }

    Repeater {
        model: root.bars

        delegate: Rectangle {
            required property int index

            readonly property real wave:
                (Math.sin(index * 0.92 + root.phase) * 0.5 + 0.5)
                * (0.55 + 0.45 * Math.abs(Math.sin(index * 0.37 + 0.8)))

            x: index * 4
            width: 2
            radius: 1
            color: root.color
            height: Math.max(2.5, 2.5 + Math.pow(wave, 1.8) * (root.height - 2.5))
            y: Math.round((root.height - height) / 2)
        }
    }
}
