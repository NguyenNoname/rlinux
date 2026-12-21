import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

PanelWindow {
    id: dockWin

    required property var theme

    property bool pinned: false
    readonly property bool expanded: pinned || dockHover.hovered || statsModule.trayMenuOpen
    readonly property int collapsedW: 10
    readonly property int expandedW: Math.max(92, dockContent.implicitWidth + 24)

    anchors {
        left: true
    }

    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    implicitWidth: expandedW
    implicitHeight: Math.max(120, dockContent.implicitHeight + 28)
    color: "transparent"

    mask: Region {
        item: dockPill
    }

    IpcHandler {
        target: "sidedock"

        function togglePin(): void {
            dockWin.pinned = !dockWin.pinned
        }
    }

    Item {
        id: dockPill

        width: dockWin.expanded ? dockWin.expandedW : dockWin.collapsedW
        height: parent.height
        anchors.left: parent.left
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutQuint
            }
        }

        HoverHandler {
            id: dockHover
        }

        // Nền bo góc bên phải, áp sát mép trái
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -14
            radius: dockWin.theme.radiusDock
            color: dockWin.theme.expressiveStyle
                ? dockWin.theme.colSoft
                : dockWin.theme.colBg
            border.width: dockWin.theme.expressiveStyle
                ? (dockWin.pinned ? 2 : 0)
                : 2
            border.color: dockWin.pinned
                ? dockWin.theme.colTeal
                : (dockWin.expanded
                    ? Qt.rgba(dockWin.theme.colTeal.r, dockWin.theme.colTeal.g, dockWin.theme.colTeal.b, 0.55)
                    : dockWin.theme.colSoft)
        }

        // Vạch báo nhỏ khi đang thu gọn
        Rectangle {
            visible: !dockWin.expanded
            anchors.centerIn: parent
            width: dockWin.theme.expressiveStyle ? 4 : 3
            height: dockWin.theme.expressiveStyle ? 38 : 34
            radius: dockWin.theme.expressiveStyle ? width / 2 : 2
            color: dockWin.theme.colTeal
            opacity: 0.75
        }

        // Nội dung bên trong (trượt mượt cùng width)
        Column {
            id: dockContent

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            opacity: dockWin.expanded ? 1 : 0
            visible: dockPill.width > 24

            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            SystemStats {
                id: statsModule
                theme: dockWin.theme
                active: dockWin.expanded
                anchorWindow: dockWin
            }
        }
    }
}
