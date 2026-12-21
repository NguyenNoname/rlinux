import Quickshell.Services.Notifications
import QtQuick

Item {
    id: root

    required property var theme
    required property var toastData
    required property var manager
    required property var notificationPanel

    readonly property bool critical: toastData && toastData.urgency === NotificationUrgency.Critical
    readonly property int expandedW: 460
    readonly property int collapsedW: 184
    readonly property color accent: critical ? theme.colRed : theme.colTeal
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.18)

    property real grow: 0
    property bool closing: false
    property bool hovered: false

    width: expandedW
    height: card.height

    function beginClose() {
        if (closing)
            return
        closing = true
        closeAnim.start()
    }

    Component.onCompleted: openAnim.start()

    NumberAnimation {
        id: openAnim
        target: root
        property: "grow"
        from: 0
        to: 1
        duration: 300
        easing.type: Easing.OutQuint
    }

    NumberAnimation {
        id: closeAnim
        target: root
        property: "grow"
        to: 0
        duration: 190
        easing.type: Easing.InCubic
        onFinished: root.manager.removeToast(root.toastData.key)
    }

    Timer {
        id: lifeTimer
        interval: root.toastData ? root.toastData.timeout : 5000
        running: root.grow >= 1 && !root.hovered && !root.closing
        repeat: false
        onTriggered: root.beginClose()
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.collapsedW + (root.expandedW - root.collapsedW) * root.grow
        height: 34 + (content.implicitHeight + 22 - 34) * root.grow
        radius: root.theme.expressiveStyle
            ? 18 + 10 * root.grow
            : 12 + 7 * root.grow
        color: root.theme.expressiveStyle ? root.theme.colSoft : root.theme.colBg
        border.width: root.theme.expressiveStyle ? 0 : 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b,
            0.35 + 0.25 * root.grow)
        clip: true
        opacity: root.grow

        // Vệt màu nhận diện urgency ở mép trái.
        Rectangle {
            width: 3
            height: parent.height - 20
            radius: 1.5
            anchors.left: parent.left
            anchors.leftMargin: 1
            anchors.verticalCenter: parent.verticalCenter
            color: root.accent
            opacity: 0.8 * root.grow
        }

        Row {
            id: content

            x: 13
            anchors.verticalCenter: parent.verticalCenter
            width: root.expandedW - 54
            spacing: 10
            opacity: Math.max(0, Math.min(1, (root.grow - 0.35) / 0.55))

            Rectangle {
                width: 30
                height: 30
                radius: root.theme.expressiveStyle ? 15 : 9
                color: root.accentSoft
                border.width: 1
                border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)

                Text {
                    anchors.centerIn: parent
                    text: root.critical ? "󰀦" : "󰂚"
                    color: root.accent
                    font.family: root.theme.fontFamily
                    font.pixelSize: 14
                }
            }

            Column {
                width: content.width - 40
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: (root.toastData.appName || "Notification").toUpperCase()
                    color: root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsXs
                    font.letterSpacing: 0.6
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.toastData.summary || "New notification"
                    color: root.theme.colFg
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsMd
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: root.toastData.body !== ""
                    text: root.toastData.body
                    color: root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsSm
                    elide: Text.ElideRight
                }
            }
        }

        // Nút đóng, chỉ hiện khi pill đã mở đủ.
        Item {
            id: closeBtn
            z: 2
            width: 18
            height: 18
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.top: parent.top
            anchors.topMargin: 8
            opacity: Math.max(0, Math.min(1, (root.grow - 0.7) / 0.3))

            Rectangle {
                anchors.fill: parent
                radius: root.theme.expressiveStyle ? 9 : 5
                color: closeArea.containsMouse ? root.accentSoft : "transparent"
            }

            Text {
                anchors.centerIn: parent
                text: "×"
                color: closeArea.containsMouse ? root.accent : root.theme.colMuted
                font.family: root.theme.fontFamily
                font.pixelSize: 14
            }

            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.beginClose()
            }
        }

        MouseArea {
            id: cardArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.hovered = true
            onExited: root.hovered = false
            onClicked: {
                if (root.notificationPanel)
                    root.notificationPanel.open()
                root.beginClose()
            }
        }
    }
}
