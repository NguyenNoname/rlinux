import Quickshell.Services.Notifications
import QtQuick

Rectangle {
    id: root

    required property var theme
    required property var notification

    readonly property bool hasNotif: notification !== null && notification !== undefined
    readonly property bool critical: hasNotif && notification.urgency === NotificationUrgency.Critical
    readonly property bool low: hasNotif && notification.urgency === NotificationUrgency.Low
    readonly property color accent: critical
        ? theme.colRed
        : (low ? theme.colMuted : theme.colTeal)

    width: parent.width
    implicitHeight: content.implicitHeight + (theme.expressiveStyle ? 22 : 18)
    radius: theme.expressiveStyle ? theme.radiusCard : theme.radiusMd
    color: theme.colSoft
    border.width: theme.expressiveStyle
        ? (critical ? 2 : 0)
        : (critical || theme.blackMode ? 1 : 0)
    border.color: critical ? theme.colRed : theme.colBorder

    // Vạch màu báo mức ưu tiên
    Rectangle {
        width: 3
        height: parent.height - 18
        radius: 1.5
        x: 0
        y: 9
        color: root.accent
        opacity: root.critical ? 1 : 0.7
    }

    Column {
        id: content
        x: 13
        y: 9
        width: parent.width - 26
        spacing: 6

        Row {
            width: parent.width
            spacing: 8

            Column {
                width: parent.width - 28
                spacing: 3

                Text {
                    visible: root.hasNotif && !!notification.appName
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.hasNotif ? (notification.appName || "") : ""
                    color: root.accent
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsXs
                    font.bold: true
                }

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: (root.hasNotif && notification.summary)
                        ? notification.summary
                        : root.theme.tr("notification")
                    color: root.theme.colFg
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsMd
                    font.bold: true
                }

                Text {
                    visible: root.hasNotif && !!notification.body
                    width: parent.width
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: root.hasNotif ? (notification.body || "") : ""
                    color: root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsSm
                    lineHeight: 1.1
                }
            }

            Rectangle {
                width: 20
                height: 20
                radius: root.theme.expressiveStyle ? width / 2 : root.theme.radiusSm
                color: dismissArea.containsMouse ? root.theme.colHover : "transparent"
                anchors.top: parent.top

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    color: dismissArea.containsMouse ? root.theme.colRed : root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    id: dismissArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.hasNotif && typeof notification.dismiss === "function")
                            notification.dismiss()
                    }
                }
            }
        }

        Flow {
            visible: root.hasNotif && notification.actions && notification.actions.length > 0
            width: parent.width
            spacing: 6

            Repeater {
                model: (root.hasNotif && notification.actions) ? notification.actions : []

                delegate: Rectangle {
                    required property var modelData

                    width: actLabel.implicitWidth + 16
                    height: 22
                    radius: root.theme.expressiveStyle ? 11 : root.theme.radiusSm
                    color: actArea.containsMouse
                        ? root.theme.colHover
                        : (root.theme.expressiveStyle ? root.theme.colWell : root.theme.colBg)
                    border.width: root.theme.expressiveStyle ? 0 : 1
                    border.color: root.theme.colBorder

                    Text {
                        id: actLabel
                        anchors.centerIn: parent
                        text: modelData ? (modelData.text || "") : ""
                        color: root.theme.colFg
                        font.family: root.theme.fontFamily
                        font.pixelSize: root.theme.fsXs
                        font.bold: true
                    }

                    MouseArea {
                        id: actArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData && typeof modelData.invoke === "function")
                                modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
