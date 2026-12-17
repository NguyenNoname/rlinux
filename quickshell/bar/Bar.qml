import Quickshell
import QtQuick
import QtQuick.Shapes
import "../controlcenter"

PanelWindow {
    id: win

    required property var theme
    required property var notifManager
    required property var launcher
    property var themeMenu: null

    readonly property alias controlCenter: ccPanel
    readonly property bool ccOpen: ccPanel.isOpen

    anchors {
        top: true
    }

    exclusiveZone: theme.barH
    implicitHeight: Math.max(theme.barH, theme.barH + ccPanel.implicitHeight + 24)
    implicitWidth: Math.max(540, pill.expandedW + 40)
    color: "transparent"

    mask: Region {
        item: pill
    }

    // --- Khung xương Shape kiểu doiz: biến đổi mượt từ Bar -> Control Center ---
    Item {
        id: pill

        readonly property real collapsedW: Math.max(196, content.implicitWidth + 30 + 2 * win.theme.ear)
        readonly property real expandedW: ccPanel.panelWidth + 28 + 2 * win.theme.ear
        readonly property real targetW: win.ccOpen ? expandedW : collapsedW
        readonly property real targetH: win.ccOpen ? (win.theme.barH + ccPanel.implicitHeight + 16) : win.theme.barH

        property real w: targetW
        property real h: targetH

        width: w
        height: h
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        clip: true

        Behavior on w {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutQuint
            }
        }

        Behavior on h {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutQuint
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: win.theme.colBg

                startX: 0
                startY: 0

                PathLine { x: pill.w; y: 0 }
                PathArc {
                    x: pill.w - win.theme.ear
                    y: win.theme.ear
                    radiusX: win.theme.ear
                    radiusY: win.theme.ear
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: pill.w - win.theme.ear; y: pill.h - 14 }
                PathArc {
                    x: pill.w - win.theme.ear - 14
                    y: pill.h
                    radiusX: 14
                    radiusY: 14
                    direction: PathArc.Clockwise
                }
                PathLine { x: win.theme.ear + 14; y: pill.h }
                PathArc {
                    x: win.theme.ear
                    y: pill.h - 14
                    radiusX: 14
                    radiusY: 14
                    direction: PathArc.Clockwise
                }
                PathLine { x: win.theme.ear; y: win.theme.ear }
                PathArc {
                    x: 0
                    y: 0
                    radiusX: win.theme.ear
                    radiusY: win.theme.ear
                    direction: PathArc.Counterclockwise
                }
            }
        }

        // Hàng Bar trên cùng (luôn giữ nguyên)
        Row {
            id: content

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((win.theme.barH - height) / 2)
            spacing: 10

            LauncherButton {
                theme: win.theme
                launcher: win.launcher
                anchors.verticalCenter: parent.verticalCenter
            }

            ClockWorkspaces {
                theme: win.theme
                anchors.verticalCenter: parent.verticalCenter
            }

            CavaVisualizer {
                theme: win.theme
                anchors.verticalCenter: parent.verticalCenter
            }

            NotificationBell {
                theme: win.theme
                notifManager: win.notifManager
                controlCenter: ccPanel
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Phần Control Center trồi xuống bên trong cùng 1 đảo đen
        ControlCenter {
            id: ccPanel

            theme: win.theme
            notifManager: win.notifManager
            hostWindow: win
            themeMenu: win.themeMenu

            anchors.horizontalCenter: parent.horizontalCenter
            y: win.ccOpen ? win.theme.barH + 4 : win.theme.barH + 18
            opacity: win.ccOpen ? 1 : 0
            visible: pill.h > win.theme.barH + 10

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            Behavior on y {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutQuint
                }
            }
        }
    }
}
