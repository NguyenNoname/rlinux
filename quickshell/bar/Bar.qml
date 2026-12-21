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
    property var settingsMenu: null
    property var wallpaperPicker: null

    readonly property alias controlCenter: ccPanel
    readonly property bool ccOpen: ccPanel.isOpen

    anchors {
        top: true
    }

    exclusiveZone: theme.barH
    implicitHeight: win.theme.expressiveStyle
        ? Math.max(560, theme.barH + ccPanel.implicitHeight + 24)
        : Math.max(theme.barH, theme.barH + ccPanel.implicitHeight + 24)
    implicitWidth: Math.max(540, pill.expandedW + 40)
    color: "transparent"

    mask: Region {
        item: pill
    }

    // --- Khung xương Shape kiểu doiz: biến đổi mượt từ Bar -> Control Center ---
    Item {
        id: pill

        readonly property real collapsedW: Math.max(196, content.implicitWidth + 30 + 2 * win.theme.ear)
        readonly property real expandedW: win.theme.expressiveStyle
            ? ccPanel.expPanelWidth + 2 * win.theme.ear
            : ccPanel.panelWidth + 28 + 2 * win.theme.ear
        // Chiều cao đích của CC (khi đang mở); animate riêng để lúc đổi trang
        // chi tiết panel giãn/co mượt thay vì giật.
        property real desiredOpenH: win.theme.expressiveStyle
            ? ccPanel.implicitHeight
            : win.theme.barH + ccPanel.implicitHeight + 16
        Behavior on desiredOpenH {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutQuint
            }
        }

        // Một tiến trình duy nhất (0 = bar gọn, 1 = CC mở) điều khiển kích
        // thước, bo góc và độ mờ nội dung để morph liền mạch kiểu M3 Expressive.
        property real openT: win.ccOpen ? 1 : 0
        Behavior on openT {
            NumberAnimation {
                duration: win.ccOpen ? 340 : 250
                easing.type: Easing.OutQuint
            }
        }

        // Bề ngang dẫn nhẹ trước chiều cao, giữ nguyên tai lõm ở mép trên như video.
        readonly property real widthEase: 1 - Math.pow(1 - openT, 1.55)
        property real w: collapsedW + (expandedW - collapsedW) * widthEase
        property real h: win.theme.barH + Math.max(0, desiredOpenH - win.theme.barH) * openT
        property real topRadius: win.theme.ear

        width: w
        height: h
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        clip: true

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                // Style video: đảo bar + panel CC dùng chung 1 màu nền duy nhất
                // (panelBg của CC) để không lộ viền/đen lệch khi morph.
                fillColor: win.theme.expressiveStyle
                    ? win.theme.expPanelBg
                    : win.theme.barBg

                startX: 0
                startY: 0

                PathLine { x: pill.w; y: 0 }
                PathArc {
                    x: pill.w - pill.topRadius
                    y: pill.topRadius
                    radiusX: pill.topRadius
                    radiusY: pill.topRadius
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: pill.w - pill.topRadius; y: pill.h - win.theme.barBottomRadius }
                PathArc {
                    x: pill.w - pill.topRadius - win.theme.barBottomRadius
                    y: pill.h
                    radiusX: win.theme.barBottomRadius
                    radiusY: win.theme.barBottomRadius
                    direction: PathArc.Clockwise
                }
                PathLine { x: pill.topRadius + win.theme.barBottomRadius; y: pill.h }
                PathArc {
                    x: pill.topRadius
                    y: pill.h - win.theme.barBottomRadius
                    radiusX: win.theme.barBottomRadius
                    radiusY: win.theme.barBottomRadius
                    direction: PathArc.Clockwise
                }
                PathLine { x: pill.topRadius; y: pill.topRadius }
                PathArc {
                    x: 0
                    y: 0
                    radiusX: pill.topRadius
                    radiusY: pill.topRadius
                    direction: PathArc.Counterclockwise
                }
            }
        }

        // Hàng Bar trên cùng (luôn giữ nguyên). Ở style video, khi CC mở thì
        // hàng bar ẩn ngay lập tức để nhường chỗ cho CC, không trượt theo đảo.
        Row {
            id: content

            // Ở style video: ghim vị trí theo bề rộng đảo thu gọn để lúc đóng
            // CC các icon hiện lại đúng chỗ, không bị trượt ngang.
            x: (Math.min(pill.w, pill.collapsedW) - width) / 2
            y: Math.round((win.theme.barH - height) / 2)
            spacing: win.theme.expressiveStyle ? 9 : 10
            // Style video: icon bar mờ đi thật nhanh lúc mở CC; lúc đóng chỉ
            // hiện lại khi đảo đã thu gần về kích thước bar để không chồng lớp.
            readonly property real barReveal: 1 - Math.max(0, Math.min(1,
                (pill.w - pill.collapsedW) / Math.max(1, pill.collapsedW * 0.16)))
            opacity: win.theme.expressiveStyle
                ? (win.ccOpen ? Math.max(0, 1 - pill.openT * 6) : barReveal)
                : 1
            enabled: opacity > 0.05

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
            settingsMenu: win.settingsMenu
            wallpaperPicker: win.wallpaperPicker
            launcher: win.launcher

            anchors.horizontalCenter: parent.horizontalCenter
            // Style video: CC luôn nằm y=0 (trượt ra từ trong đảo đang giãn),
            // không chạy dọc theo chiều cao như style thường.
            y: win.theme.expressiveStyle
                ? 0
                : (win.ccOpen ? win.theme.barH + 4 : win.theme.barH + 18)
            // Style video: nội dung hiện dần mượt khi đảo đang mở, kèm scale nhẹ
            // giống chuyển tiếp Material 3 Expressive trong video.
            readonly property real contentT: win.theme.expressiveStyle
                ? Math.max(0, Math.min(1, (pill.openT - 0.35) / 0.50))
                : 1
            opacity: win.theme.expressiveStyle
                ? (win.ccOpen
                    ? contentT
                    : Math.max(0, Math.min(1, (pill.openT - 0.45) / 0.55)))
                : (win.ccOpen ? 1 : 0)
            visible: pill.h > win.theme.barH + 2
            topCornerRadius: pill.topRadius > 2 ? pill.topRadius : 0
            transform: [
                Translate {
                    y: win.theme.expressiveStyle && win.ccOpen
                        ? -10 * (1 - ccPanel.contentT) : 0
                },
                Scale {
                    origin.x: ccPanel.width / 2
                    origin.y: 0
                    xScale: win.theme.expressiveStyle ? (0.96 + 0.04 * ccPanel.contentT) : 1
                    yScale: win.theme.expressiveStyle ? (0.96 + 0.04 * ccPanel.contentT) : 1
                }
            ]

            Behavior on opacity {
                enabled: !win.theme.expressiveStyle
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.Linear
                }
            }

            Behavior on y {
                enabled: !win.theme.expressiveStyle
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutQuint
                }
            }
        }
    }
}
