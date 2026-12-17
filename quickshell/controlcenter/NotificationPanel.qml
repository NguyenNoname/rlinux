import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "../shared"

PanelWindow {
    id: panel

    required property var theme
    required property var notifManager

    property bool isOpen: false
    property int topMargin: 8
    property int rightMargin: 0

    readonly property var items: notifManager.notifications

    // Giới hạn chiều cao để không đè lên Control Center ở góc dưới phải
    readonly property int maxPanelHeight: (screen && screen.height > 0)
        ? Math.round(screen.height * 0.42)
        : 330

    visible: isOpen || slideBox.width > 1

    anchors {
        top: true
        right: true
    }

    margins {
        top: topMargin
        right: rightMargin
    }

    implicitWidth: theme.notifPanelW
    implicitHeight: Math.min(maxPanelHeight, Math.max(170, body.implicitHeight + 28))
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: slideBox }

    function open() {
        isOpen = true
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen)
            close()
        else
            open()
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void { panel.toggle() }
        function open(): void { panel.open() }
        function close(): void { panel.close() }
        function toggleDnd(): void { panel.notifManager.dndOn = !panel.notifManager.dndOn }
        function clear(): void { panel.notifManager.clearAll() }
    }

    Item {
        id: slideBox
        width: panel.isOpen ? panel.theme.notifPanelW : 0
        height: parent.height
        anchors.right: parent.right
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutQuint
            }
        }

        Rectangle {
            width: panel.theme.notifPanelW
            height: parent.height
            anchors.right: parent.right
            radius: panel.theme.radiusLg
        color: panel.theme.colBg
        border.width: 1
        border.color: panel.theme.colBorder

        Flickable {
            anchors.fill: parent
            anchors.margins: panel.theme.panelPad
            contentWidth: width
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: body
                width: parent.width
                spacing: panel.theme.gapMd

                // Header
                Item {
                    width: parent.width
                    height: 26

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: panel.notifManager.count > 0
                            ? ("Notifications (" + panel.notifManager.count + ")")
                            : "Notifications"
                        color: panel.theme.colFg
                        font.family: panel.theme.fontFamily
                        font.pixelSize: panel.theme.fsLg
                        font.bold: true
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: panel.theme.gapSm

                        // DND pill
                        Rectangle {
                            id: dndPill
                            width: dndRow.implicitWidth + 18
                            height: 24
                            radius: 12
                            color: panel.notifManager.dndOn
                                ? panel.theme.colRed
                                : panel.theme.colSoft
                            border.width: 1
                            border.color: panel.notifManager.dndOn
                                ? panel.theme.colRed
                                : panel.theme.colBorder

                            Behavior on color { ColorAnimation { duration: 140 } }

                            Row {
                                id: dndRow
                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    text: panel.notifManager.dndOn ? "󰂛" : "󰂚"
                                    color: panel.notifManager.dndOn
                                        ? panel.theme.colBg
                                        : panel.theme.colMuted
                                    font.family: panel.theme.fontFamily
                                    font.pixelSize: 12
                                }

                                Text {
                                    text: "DND"
                                    color: panel.notifManager.dndOn
                                        ? panel.theme.colBg
                                        : panel.theme.colMuted
                                    font.family: panel.theme.fontFamily
                                    font.pixelSize: panel.theme.fsXs
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.notifManager.dndOn = !panel.notifManager.dndOn
                            }
                        }

                        // Clear all
                        Rectangle {
                            visible: panel.notifManager.count > 0
                            width: clearTxt.implicitWidth + 12
                            height: 24
                            radius: 7
                            color: clearArea.containsMouse
                                ? panel.theme.colHover
                                : "transparent"

                            Text {
                                id: clearTxt
                                anchors.centerIn: parent
                                text: "Clear"
                                color: clearArea.containsMouse
                                    ? panel.theme.colRed
                                    : panel.theme.colMuted
                                font.family: panel.theme.fontFamily
                                font.pixelSize: panel.theme.fsSm
                                font.bold: true
                            }

                            MouseArea {
                                id: clearArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.notifManager.clearAll()
                            }
                        }
                    }
                }

                // Empty state
                Rectangle {
                    visible: panel.items.length === 0
                    width: parent.width
                    height: 86
                    radius: panel.theme.radiusMd
                    color: panel.theme.colSoft

                    Column {
                        anchors.centerIn: parent
                        spacing: panel.theme.gapSm

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: panel.notifManager.dndOn ? "󰂛" : "󰂚"
                            color: panel.notifManager.dndOn
                                ? panel.theme.colRed
                                : panel.theme.colMuted
                            font.family: panel.theme.fontFamily
                            font.pixelSize: 22
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: panel.notifManager.dndOn
                                ? "Do not disturb is on"
                                : "No notifications"
                            color: panel.theme.colMuted
                            font.family: panel.theme.fontFamily
                            font.pixelSize: panel.theme.fsMd
                        }
                    }
                }

                // Notification list
                Repeater {
                    model: panel.items

                    delegate: Item {
                        id: cardWrap

                        required property var modelData

                        width: parent.width
                        height: cardItem.implicitHeight

                        NotificationCard {
                            id: cardItem
                            theme: panel.theme
                            notification: cardWrap.modelData
                        }
                    }
                }
            }
        }
    }
}
}
