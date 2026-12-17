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

    // Tooltip tên app khi rê chuột vào Tray
    Rectangle {
        visible: root.hoveredTitle !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(190, tipText.implicitWidth + 14)
        height: 20
        radius: 6
        color: root.theme.colSoft
        border.width: 1
        border.color: root.theme.colBorder

        Text {
            id: tipText
            anchors.centerIn: parent
            width: Math.min(176, implicitWidth)
            elide: Text.ElideRight
            text: root.hoveredTitle
            color: root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: 9
        }
    }

    Flow {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.count > 0 ? Math.min(184, root.count * 38 - 6) : 0
        spacing: 6

        Repeater {
            id: trayRepeater
            model: SystemTray.items

            delegate: Item {
                id: trayItem
                required property var modelData

                property bool isHovered: trayMouse.containsMouse
                property bool isRightPressed: trayMouse.pressed && (trayMouse.pressedButtons & Qt.RightButton)
                property bool menuActive: false
                readonly property bool useGlyph: modelData
                    && (modelData.id === "Fcitx" || modelData.id === "IBus" || modelData.title === "Input Method")

                onMenuActiveChanged: root.updateMenuState()
                onIsHoveredChanged: {
                    if (isHovered && modelData) {
                        root.hoveredTitle = modelData.tooltipTitle || modelData.title || modelData.id || ""
                    } else if (!isHovered && root.hoveredTitle === (modelData ? (modelData.tooltipTitle || modelData.title || modelData.id || "") : "")) {
                        root.hoveredTitle = ""
                    }
                }

                width: 32
                height: 32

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
                    radius: 10
                    color: (trayItem.isRightPressed || trayItem.menuActive)
                        ? Qt.rgba(root.theme.colTeal.r, root.theme.colTeal.g, root.theme.colTeal.b, 0.18)
                        : (trayItem.isHovered ? root.theme.colHover : root.theme.colSoft)
                    border.color: root.theme.colTeal
                    border.width: (trayItem.isRightPressed || trayItem.menuActive || trayItem.isHovered) ? 1 : 0
                    scale: (trayItem.isRightPressed || trayItem.menuActive)
                        ? 1.08
                        : (trayItem.isHovered ? 1.05 : 1.0)

                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }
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
                    colorizationColor: (trayItem.isRightPressed || trayItem.menuActive || trayItem.isHovered)
                        ? root.theme.colTeal
                        : root.theme.colFg
                    opacity: (trayItem.isRightPressed || trayItem.menuActive || trayItem.isHovered) ? 1 : 0.85
                }

                Text {
                    anchors.centerIn: parent
                    visible: trayItem.useGlyph
                    text: ""
                    color: (trayItem.isRightPressed || trayItem.menuActive || trayItem.isHovered)
                        ? root.theme.colTeal
                        : root.theme.colFg
                    opacity: (trayItem.isRightPressed || trayItem.menuActive || trayItem.isHovered) ? 1 : 0.85
                    font.family: root.theme.fontFamily
                    font.pixelSize: 17
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (!trayItem.modelData) return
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
