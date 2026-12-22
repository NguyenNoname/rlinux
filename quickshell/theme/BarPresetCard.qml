import QtQuick

// Thẻ chọn mẫu thanh bar (Island / Utility) trong Settings → Kiểu bar.
Item {
    id: root

    required property var theme
    property string mode: "island"
    property bool active: false

    signal picked()

    implicitHeight: 132

    readonly property bool island: mode === "island"

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: root.active
            ? root.theme.mixColor(root.theme.colWell, root.theme.accent, 0.16)
            : root.theme.colSoft
        border.width: root.active ? 2 : 1
        border.color: root.active ? root.theme.accent : root.theme.colBorder

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    // Khung xem trước thu nhỏ.
    Rectangle {
        id: preview

        x: 10
        y: 10
        width: parent.width - 20
        height: 58
        radius: 14
        color: root.theme.colWell
        border.width: 1
        border.color: root.theme.colBorder
        clip: true

        // ── Island: đảo gọn giữa khung ────────────────────────────────
        Rectangle {
            visible: root.island
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.72
            height: 22
            radius: 11
            color: root.theme.barBg
            border.width: 1
            border.color: root.theme.colBorder

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: root.theme.colMuted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: root.theme.colMuted
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 18
                    height: 6
                    radius: 3
                    color: root.theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: 5

                    delegate: Rectangle {
                        required property int index
                        width: index === 0 ? 12 : 5
                        height: 6
                        radius: 3
                        color: index === 0
                            ? root.theme.accent
                            : root.theme.mixColor(root.theme.barBg,
                                root.theme.colMuted, 0.55)
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: 4

                    delegate: Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: root.theme.colMuted
                        opacity: 0.7
                    }
                }
            }
        }

        // ── Utility: bar full-width với ô ngày, cava, stats ───────────
        Rectangle {
            visible: !root.island
            x: 4
            y: 5
            width: parent.width - 8
            height: parent.height - 10
            radius: 9
            color: root.theme.barBg
            border.width: 1
            border.color: root.theme.colBorder

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Repeater {
                    model: 3

                    delegate: Rectangle {
                        required property int index
                        width: 11
                        height: 11
                        radius: 3
                        color: index === 0
                            ? root.theme.accent
                            : root.theme.mixColor(root.theme.colSoft,
                                root.theme.colMuted, 0.35)
                    }
                }

                Rectangle {
                    width: 20
                    height: 10
                    radius: 2
                    color: "transparent"

                    Row {
                        anchors.centerIn: parent
                        spacing: 1.5

                        Repeater {
                            model: 6

                            delegate: Rectangle {
                                required property int index
                                width: 1.5
                                height: 3 + ((index * 5) % 7)
                                radius: 0.75
                                color: root.theme.colTeal
                                anchors.bottom: parent.bottom
                            }
                        }
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 4

                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    color: root.theme.colBlue
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 28
                    height: 5
                    radius: 2.5
                    color: root.theme.colFg
                    opacity: 0.55
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: 3

                    delegate: Rectangle {
                        width: 10
                        height: 5
                        radius: 2.5
                        color: root.theme.colMuted
                        opacity: 0.75
                    }
                }

                Rectangle {
                    width: 13
                    height: 13
                    radius: 6.5
                    color: root.theme.mixColor(root.theme.colSoft,
                        root.theme.colRed, 0.45)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        spacing: 2

        Row {
            spacing: 6

            Rectangle {
                width: 7
                height: 7
                radius: 3.5
                anchors.verticalCenter: parent.verticalCenter
                color: root.active ? root.theme.accent : root.theme.colMuted
            }

            Text {
                text: root.island ? "Island" : "Utility"
                color: root.theme.colFg
                font.family: root.theme.fontFamily
                font.pixelSize: 13
                font.bold: true
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.island
                ? (root.theme.language === "vi"
                    ? "Đảo gọn giữa màn hình · giờ, workspace, status"
                    : "Compact center island · clock, workspaces, status")
                : (root.theme.language === "vi"
                    ? "Full-width · ô ngày, cava, thời tiết, media, stats"
                    : "Full-width · date tiles, cava, weather, media, stats")
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }
}
