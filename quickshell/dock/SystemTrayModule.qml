import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Effects

Column {
    id: root

    required property var theme
    required property var anchorWindow

    property bool anyMenuOpen: false
    property string hoveredTitle: ""
    readonly property int count: trayRepeater.count

    width: parent ? parent.width : 200
    spacing: 6

    function updateMenuState() {
        var open = false
        for (var i = 0; i < trayRepeater.count; i++) {
            var item = trayRepeater.itemAt(i)
            if (item && item.menuActive) {
                open = true
                break
            }
        }
        anyMenuOpen = open
    }

    // Header kiêm tooltip: tên app hiện tại thay cho "APPS" khi rê chuột.
    Rectangle {
        width: parent.width
        height: 32
        radius: root.theme.expressiveStyle ? height / 2 : 10
        color: root.theme.expressiveStyle ? root.theme.colRaised : root.theme.colSoft
        border.width: root.theme.expressiveStyle ? 0 : 1
        border.color: root.theme.colBorder

        Item {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍜"
                    color: root.theme.colTeal
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                }

                Text {
                    width: root.width - 76
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: root.hoveredTitle !== "" ? root.hoveredTitle : "APPS"
                    color: root.hoveredTitle !== "" ? root.theme.colFg : root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: root.hoveredTitle !== "" ? 0 : 1.5
                }
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.count > 0 ? String(root.count) : "—"
                color: root.count > 0 ? root.theme.colTeal : root.theme.colMuted
                font.family: root.theme.fontFamily
                font.pixelSize: 9
                font.bold: true
            }
        }
    }

    // Lưới icon app, chỉ hiện khi có item.
    Rectangle {
        visible: root.count > 0
        width: parent.width
        height: trayFlow.implicitHeight + 14
        radius: root.theme.radiusCard
        color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colSoft
        border.width: root.theme.expressiveStyle ? 0 : 1
        border.color: root.theme.colBorder

        Flow {
            id: trayFlow
            anchors.centerIn: parent
            width: parent.width - 14
            spacing: 6

            Repeater {
                id: trayRepeater
                model: SystemTray.items

                delegate: Item {
                    id: trayItem
                    required property var modelData

                    property bool isHovered: trayMouse.containsMouse
                    property bool isRightPressed: trayMouse.pressed
                        && (trayMouse.pressedButtons & Qt.RightButton)
                    property bool menuActive: false
                    readonly property bool useGlyph: modelData
                        && (modelData.id === "Fcitx" || modelData.id === "IBus"
                            || modelData.title === "Input Method")

                    onMenuActiveChanged: root.updateMenuState()
                    onIsHoveredChanged: {
                        if (isHovered && modelData) {
                            root.hoveredTitle = modelData.tooltipTitle
                                || modelData.title || modelData.id || ""
                        } else if (!isHovered && root.hoveredTitle === (modelData
                                ? (modelData.tooltipTitle || modelData.title || modelData.id || "")
                                : "")) {
                            root.hoveredTitle = ""
                        }
                    }

                    width: 30
                    height: 30

                    QsMenuAnchor {
                        id: trayMenuAnchor
                        menu: trayItem.modelData ? trayItem.modelData.menu : null
                        anchor.window: root.anchorWindow
                        anchor.item: trayItem
                        anchor.edges: Edges.Right
                        anchor.gravity: Edges.Right
                        onOpened: trayItem.menuActive = true
                        onClosed: trayItem.menuActive = false
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: root.theme.expressiveStyle ? 11 : 9
                        color: (trayItem.isRightPressed || trayItem.menuActive)
                            ? (root.theme.expressiveStyle
                                ? root.theme.accent
                                : Qt.rgba(root.theme.colTeal.r, root.theme.colTeal.g,
                                    root.theme.colTeal.b, 0.18))
                            : (trayItem.isHovered
                                ? (root.theme.expressiveStyle
                                    ? root.theme.colHover
                                    : root.theme.colHover)
                                : (root.theme.expressiveStyle
                                    ? root.theme.colRaised
                                    : root.theme.colBg))
                        border.width: root.theme.expressiveStyle
                            ? 0
                            : ((trayItem.isRightPressed || trayItem.menuActive
                                || trayItem.isHovered) ? 1 : 0)
                        border.color: root.theme.colTeal

                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    Image {
                        id: trayIcon
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        source: trayItem.modelData ? (trayItem.modelData.icon || "") : ""
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: trayIcon
                        source: trayIcon
                        visible: !trayItem.useGlyph
                        colorization: 1.0
                        colorizationColor: (trayItem.isRightPressed || trayItem.menuActive)
                            ? (root.theme.expressiveStyle
                                ? root.theme.onAccent
                                : root.theme.colTeal)
                            : (trayItem.isHovered
                                ? (root.theme.expressiveStyle ? root.theme.accent : root.theme.colTeal)
                                : root.theme.colFg)
                        opacity: (trayItem.isRightPressed || trayItem.menuActive
                            || trayItem.isHovered) ? 1 : 0.82
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: trayItem.useGlyph
                        text: ""
                        color: (trayItem.isRightPressed || trayItem.menuActive)
                            ? (root.theme.expressiveStyle
                                ? root.theme.onAccent
                                : root.theme.colTeal)
                            : (trayItem.isHovered
                                ? (root.theme.expressiveStyle ? root.theme.accent : root.theme.colTeal)
                                : root.theme.colFg)
                        opacity: (trayItem.isRightPressed || trayItem.menuActive
                            || trayItem.isHovered) ? 1 : 0.82
                        font.family: root.theme.fontFamily
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            if (!trayItem.modelData)
                                return
                            if (mouse.button === Qt.LeftButton) {
                                trayItem.modelData.activate()
                            } else if (mouse.button === Qt.MiddleButton) {
                                if (typeof trayItem.modelData.secondaryActivate === "function")
                                    trayItem.modelData.secondaryActivate()
                            } else if (mouse.button === Qt.RightButton) {
                                if (trayItem.modelData.menu)
                                    trayMenuAnchor.open()
                                else if (typeof trayItem.modelData.secondaryActivate === "function")
                                    trayItem.modelData.secondaryActivate()
                            }
                        }
                        onWheel: function(wheel) {
                            if (trayItem.modelData && typeof trayItem.modelData.scroll === "function")
                                trayItem.modelData.scroll(wheel.angleDelta.y, false)
                        }
                    }
                }
            }
        }
    }
}
