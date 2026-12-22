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
    implicitWidth: win.theme.expressiveStyle
        ? Math.max(540, pill.expandedW + 40)
        : (win.screen ? win.screen.width : 1920)
    color: "transparent"

    mask: Region {
        item: pill
    }

    // --- Khung xương Shape kiểu doiz: biến đổi mượt từ Bar -> Control Center ---
    Item {
        id: pill

        readonly property real collapsedW: win.theme.expressiveStyle
            ? Math.max(196, content.implicitWidth + 30 + 2 * win.theme.ear)
            : Math.max(480, (win.screen ? win.screen.width : 1920) - 20)
        readonly property real expandedW: win.theme.expressiveStyle
            ? ccPanel.expPanelWidth + 2 * win.theme.ear
            : ccPanel.panelWidth + 28 + 2 * win.theme.ear
        // Chiều cao đích của CC (khi đang mở); animate riêng để lúc đổi trang
        // chi tiết panel giãn/co mượt thay vì giật.
        property real desiredOpenH: win.theme.expressiveStyle
            ? ccPanel.implicitHeight
            : ccPanel.implicitHeight + 8
        Behavior on desiredOpenH {
            NumberAnimation {
                duration: 170
                easing.type: Easing.OutCubic
            }
        }

        // Một tiến trình duy nhất (0 = bar gọn, 1 = CC mở) điều khiển đồng đều
        // cả rộng, cao và độ mờ nội dung để mở/đóng cân đối, không bị khựng.
        property real openT: win.ccOpen ? 1 : 0
        Behavior on openT {
            NumberAnimation {
                duration: win.ccOpen ? 230 : 190
                easing.type: Easing.OutCubic
            }
        }

        property real w: collapsedW + (expandedW - collapsedW) * openT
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
        // Island (expressive): đảo gọn giữa màn hình.
        Row {
            id: content

            visible: win.theme.expressiveStyle
            // Ở style video: ghim vị trí theo bề rộng đảo thu gọn để lúc đóng
            // CC các icon hiện lại đúng chỗ, không bị trượt ngang.
            x: (Math.min(pill.w, pill.collapsedW) - width) / 2
            y: Math.round((win.theme.barH - height) / 2)
            spacing: 9
            // Style video: icon bar mờ đi thật nhanh lúc mở CC; lúc đóng chỉ
            // hiện lại khi đảo đã thu gần về kích thước bar để không chồng lớp.
            readonly property real barReveal: 1 - Math.max(0, Math.min(1,
                (pill.w - pill.collapsedW) / Math.max(1, pill.collapsedW * 0.16)))
            opacity: win.ccOpen ? Math.max(0, 1 - pill.openT * 6) : barReveal
            enabled: opacity > 0.05

            IslandBar {
                theme: win.theme
                launcher: win.launcher
                cc: ccPanel
                notifManager: win.notifManager
                settingsMenu: win.settingsMenu
            }
        }

        // Utility (classic): bar full-width, nội dung giãn 3 cụm trái/giữa/phải.
        // Khi CC mở, nội dung bar mờ nhanh rồi pill co lại thành panel CC.
        Item {
            id: utilityContent

            visible: !win.theme.expressiveStyle
            x: 18
            y: 0
            width: Math.max(0, pill.w - 36)
            height: win.theme.barH
            opacity: win.ccOpen
                ? Math.max(0, 1 - pill.openT * 8)
                : Math.max(0, 1 - pill.openT * 6)
            enabled: opacity > 0.05

            UtilityBar {
                anchors.fill: parent
                theme: win.theme
                cc: ccPanel
                notifManager: win.notifManager
                settingsMenu: win.settingsMenu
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
                : (win.ccOpen ? 0 : win.theme.barH + 18)
            // Style video: nội dung CC fade-in/out đều theo cùng openT.
            readonly property real contentT: win.theme.expressiveStyle
                ? Math.max(0, Math.min(1, (pill.openT - 0.25) / 0.65))
                : 1
            opacity: win.theme.expressiveStyle
                ? (win.ccOpen
                    ? contentT
                    : Math.max(0, Math.min(1, (pill.openT - 0.45) / 0.55)))
                : (win.ccOpen ? 1 : 0)
            visible: pill.h > win.theme.barH + 2
            layer.enabled: win.theme.expressiveStyle && pill.openT > 0.01 && pill.openT < 0.99
            topCornerRadius: pill.topRadius > 2 ? pill.topRadius : 0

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
