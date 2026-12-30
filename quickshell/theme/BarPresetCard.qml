import QtQuick

// Thẻ chọn mẫu thanh bar (Old / Island / Utility / Style 4) trong Settings → Kiểu bar.
Item {
    id: root

    required property var theme
    property string mode: "old"
    property bool active: false

    signal picked()

    implicitHeight: 126

    readonly property bool old: mode === "old"
    readonly property bool island: mode === "island"
    readonly property bool utility: mode === "utility"
    readonly property bool style4: mode === "style4"

    Rectangle {
        anchors.fill: parent
        radius: 22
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

        x: 8
        y: 8
        width: parent.width - 16
        height: 56
        radius: 12
        color: root.theme.colWell
        border.width: 1
        border.color: root.theme.colBorder
        clip: true

        // ── Old: đảo gọn cũ (launcher · giờ · dots · cava · chuông) ────
        Rectangle {
            visible: root.old
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.82
            height: 20
            radius: 10
            color: root.theme.barBg
            border.width: 1
            border.color: root.theme.colBorder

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
                    width: 12
                    height: 4
                    radius: 2
                    color: root.theme.colFg
                    opacity: 0.75
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 9
                    height: 4
                    radius: 2
                    color: root.theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }

                Row {
                    spacing: 2
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        width: 10
                        height: 5
                        radius: 2.5
                        color: root.theme.accent
                    }

                    Repeater {
                        model: 2

                        delegate: Rectangle {
                            width: 5
                            height: 5
                            radius: 2.5
                            color: root.theme.colMuted
                            opacity: 0.55
                        }
                    }
                }

                Row {
                    spacing: 1.5
                    anchors.verticalCenter: parent.verticalCenter

                    Repeater {
                        model: 4

                        delegate: Rectangle {
                            required property int index
                            width: 1.5
                            height: 3 + ((index * 4) % 6)
                            radius: 0.75
                            color: root.theme.colMuted
                            anchors.bottom: parent.bottom
                            opacity: 0.8
                        }
                    }
                }

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: root.theme.colMuted
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        // ── Island: đảo gọn giữa khung ────────────────────────────────
        Rectangle {
            visible: root.island
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.86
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
                    width: 16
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
                    model: 4

                    delegate: Rectangle {
                        required property int index
                        width: index === 0 ? 10 : 5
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
                spacing: 3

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
            visible: root.utility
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
                    width: 22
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

        // ── Style 4: thanh mảnh + capsule pill kiểu M3 Expressive ─────
        Rectangle {
            visible: root.style4
            x: 0
            y: 10
            width: parent.width
            height: 18
            radius: 0
            color: root.theme.colBg

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Rectangle {
                    width: 46
                    height: 14
                    radius: 7
                    color: root.theme.mixColor(root.theme.colBg, root.theme.colFg, 0.14)

                    Row {
                        anchors.centerIn: parent
                        spacing: 2

                        Rectangle {
                            width: 10
                            height: 8
                            radius: 4
                            color: root.theme.colAccentSoft
                        }

                        Repeater {
                            model: 3

                            delegate: Rectangle {
                                width: 3
                                height: 3
                                radius: 1.5
                                anchors.verticalCenter: parent.verticalCenter
                                color: root.theme.colMuted
                                opacity: 0.7
                            }
                        }

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: root.theme.colBlue
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Rectangle {
                    width: 14
                    height: 3
                    radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.theme.colMuted
                    opacity: 0.6
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 14
                radius: 7
                color: root.theme.mixColor(root.theme.colBg, root.theme.colFg, 0.14)

                Row {
                    anchors.centerIn: parent
                    spacing: 2

                    Rectangle {
                        width: 8
                        height: 5
                        radius: 1.5
                        color: root.theme.colFg
                        opacity: 0.85
                    }

                    Rectangle {
                        width: 5
                        height: 4
                        radius: 1.5
                        color: root.theme.accent
                    }

                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        color: root.theme.colBlue
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Rectangle {
                    width: 44
                    height: 14
                    radius: 7
                    color: root.theme.mixColor(root.theme.colBg, root.theme.colFg, 0.14)

                    Row {
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: 4

                            delegate: Rectangle {
                                width: 4
                                height: 4
                                radius: 2
                                anchors.verticalCenter: parent.verticalCenter
                                color: root.theme.colMuted
                                opacity: 0.8
                            }
                        }

                        Rectangle {
                            width: 8
                            height: 4
                            radius: 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.theme.accent
                            opacity: 0.85
                        }
                    }
                }
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        spacing: 2

        Row {
            spacing: 5

            Rectangle {
                width: 6
                height: 6
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: root.active ? root.theme.accent : root.theme.colMuted
            }

            Text {
                text: root.old
                    ? (root.theme.language === "vi" ? "Bar cũ" : "Original")
                    : (root.island
                        ? "Island"
                        : (root.utility ? "Utility" : "Style 4"))
                color: root.theme.colFg
                font.family: root.theme.fontFamily
                font.pixelSize: 12
                font.bold: true
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: root.old
                ? (root.theme.language === "vi"
                    ? "Launcher · giờ, workspace · cava · chuông"
                    : "Launcher · clock, workspaces · cava · bell")
                : (root.island
                    ? (root.theme.language === "vi"
                        ? "Đảo gọn · giờ, workspace, status"
                        : "Island · clock, workspaces, status")
                    : (root.utility
                        ? (root.theme.language === "vi"
                            ? "Full-width · workspace, giờ, cava, thời tiết, stats"
                            : "Full-width · workspaces, clock, cava, weather, stats")
                        : (root.theme.language === "vi"
                            ? "Mảnh · media, stats, giờ, ngày, thời tiết"
                            : "Slim · media, stats, clock, weather")))
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 8
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()
    }
}
