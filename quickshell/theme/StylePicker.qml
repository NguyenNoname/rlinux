import QtQuick

// Chọn phong cách giao diện:
// - classic: giữ nguyên bộ gốc đang build
// - expressive: Material 3 Expressive giống video (tonal, bo lớn, pill)
Item {
    id: root

    required property var theme
    property string current: "classic"

    signal picked(string mode)

    implicitHeight: column.implicitHeight

    Column {
        id: column
        width: parent.width
        spacing: 6

        Text {
            text: root.theme.tr("styleTitle")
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
                    { "mode": "classic" },
                    { "mode": "expressive" }
                ]

                delegate: Rectangle {
                    required property var modelData

                    readonly property bool active: root.current === modelData.mode
                    readonly property bool classicCell: modelData.mode === "classic"
                    readonly property bool exp: root.theme.expressiveStyle

                    width: (parent.width - 8) / 2
                    height: 56
                    radius: active
                        ? (root.theme.expressiveStyle ? 20 : 7)
                        : root.theme.radiusChip
                    color: active
                        ? (root.theme.expressiveStyle ? root.theme.accent : root.theme.colHover)
                        : root.theme.colSoft
                    border.width: root.theme.expressiveStyle ? 0 : 1
                    border.color: active ? root.theme.accent : root.theme.colBorder

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        anchors.topMargin: 7
                        anchors.bottomMargin: 7
                        spacing: 8

                        // Icon xem trước: vuông bo vừa (classic) vs pill bo lớn (expressive)
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 28
                            radius: classicCell ? 5 : 14
                            color: classicCell ? "#1d2021" : "#000000"
                            border.width: 1
                            border.color: Qt.rgba(root.theme.colFg.r, root.theme.colFg.g,
                                root.theme.colFg.b, 0.22)

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 12
                                height: classicCell ? 5 : 8
                                radius: height / 2
                                color: root.theme.accent
                            }
                        }

                        Column {
                            width: parent.width - 28 - 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: classicCell
                                    ? root.theme.tr("styleClassic")
                                    : root.theme.tr("styleExpressive")
                                color: active
                                    ? (exp
                                        ? root.theme.onColor(root.theme.accent)
                                        : root.theme.colFg)
                                    : root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsSm
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: classicCell
                                    ? root.theme.tr("styleClassicHint")
                                    : root.theme.tr("styleExpressiveHint")
                                color: active && exp
                                    ? root.theme.onColor(root.theme.accent)
                                    : root.theme.colMuted
                                opacity: active && exp ? 0.72 : 1
                                font.family: root.theme.fontFamily
                                font.pixelSize: 8
                            }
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
