import QtQuick

// Chọn nền khung bar: đen thuần #000000 hoặc theo base của theme.
Item {
    id: root

    required property var theme
    property string current: "default"

    signal picked(string mode)

    implicitHeight: column.implicitHeight

    Column {
        id: column
        width: parent.width
        spacing: 6

        Text {
            text: root.theme.tr("barBg")
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
            font.bold: true
            font.letterSpacing: 1
        }

        Row {
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    {
                        "mode": "default",
                        "label": root.theme.tr("barBgDefault"),
                        "dot": root.theme.shellBgFor("default")
                    },
                    {
                        "mode": "theme",
                        "label": root.theme.tr("barBgTheme"),
                        "dot": root.theme.shellBgFor("theme")
                    }
                ]

                delegate: Rectangle {
                    required property var modelData

                    readonly property bool active: root.current === modelData.mode
                    readonly property bool exp: root.theme.expressiveStyle

                    width: (parent.width - 8) / 2
                    height: 32
                    radius: root.theme.expressiveStyle ? height / 2 : 7
                    color: active
                        ? (root.theme.expressiveStyle ? root.theme.accent : root.theme.colHover)
                        : root.theme.colSoft
                    border.width: root.theme.expressiveStyle ? 0 : 1
                    border.color: active ? root.theme.accent : root.theme.colBorder

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            height: 12
                            radius: 6
                            color: modelData.dot
                            border.width: 1
                            border.color: Qt.rgba(root.theme.colFg.r, root.theme.colFg.g,
                                root.theme.colFg.b, 0.25)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: active
                                ? (exp ? root.theme.onColor(root.theme.accent) : root.theme.colFg)
                                : root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsXs
                            font.bold: active
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked(modelData.mode)
                    }
                }
            }
        }
    }
}
