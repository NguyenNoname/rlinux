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
    // 4 kiểu bar: old (bar cũ của user), island (mẫu 1), utility (mẫu 2),
    // style4 (thanh mảnh full-width kiểu monolith).
    readonly property string preset: theme.barPresetMode
    readonly property bool utilityPreset: preset === "utility"
    readonly property bool style4Preset: preset === "style4"
    readonly property bool fullWidthPreset: utilityPreset || style4Preset

    // Đổi kiểu bar: bar mới trượt/nhích nhẹ + mờ dần vào, bề rộng pill morph mượt.
    onPresetChanged: {
        pill.enterT = 0
        presetEnter.restart()
    }

    NumberAnimation {
        id: presetEnter
        target: pill
        property: "enterT"
        from: 0
        to: 1
        duration: 340
        easing.type: Easing.OutCubic
    }

    anchors {
        top: true
    }

    exclusiveZone: theme.barH
    implicitHeight: Math.max(560, theme.barH + ccPanel.implicitHeight + 24)
    implicitWidth: fullWidthPreset
        ? (win.screen ? win.screen.width : 1920)
        : Math.max(540, pill.expandedW + 40)
    color: "transparent"

    mask: Region {
        item: pill
    }

    Component {
        id: oldBarComponent
        OldBar {
            theme: win.theme
            launcher: win.launcher
            cc: ccPanel
            notifManager: win.notifManager
        }
    }

    Component {
        id: islandBarComponent
        IslandBar {
            theme: win.theme
            launcher: win.launcher
            cc: ccPanel
            notifManager: win.notifManager
        }
    }

    Component {
        id: utilityBarComponent
        UtilityBar {
            theme: win.theme
            cc: ccPanel
            notifManager: win.notifManager
        }
    }

    Component {
        id: style4BarComponent
        Style4Bar {
            theme: win.theme
            cc: ccPanel
            notifManager: win.notifManager
            launcher: win.launcher
            themeMenu: win.themeMenu
            settingsMenu: win.settingsMenu
        }
    }

    // --- Khung xương Shape kiểu doiz: biến đổi mượt từ Bar -> Control Center ---
    Item {
        id: pill

        property real collapsedW: win.style4Preset
            ? (win.screen ? win.screen.width : 1920)
            : (win.utilityPreset
                ? Math.min(win.screen ? win.screen.width - 20 : 1900,
                    Math.max(520, utilityBarLoader.item
                        ? utilityBarLoader.item.idealWidth : 980))
                : Math.max(196, compactContent.implicitWidth + 30 + 2 * win.theme.ear))
        // Đổi presets: pill co/giãn mượt thay vì nhảy bề rộng đột ngột.
        Behavior on collapsedW {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }
        readonly property real expandedW: ccPanel.expPanelWidth + 2 * win.theme.ear

        // Tiến trình xuất hiện của nội dung bar sau khi đổi kiểu (0 → 1).
        property real enterT: 1
        // Chiều cao đích của CC (khi đang mở); animate riêng để lúc đổi trang
        // chi tiết panel giãn/co mượt thay vì giật.
        property real desiredOpenH: ccPanel.implicitHeight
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
        // style4: bar phẳng sát mép trên, chỉ bo góc khi morph sang CC.
        property real topRadius: win.theme.ear * (win.style4Preset ? openT : 1)
        property real bottomRadius: win.style4Preset
            ? win.theme.barBottomRadius * openT
            : win.theme.barBottomRadius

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
                // Bar + CC dùng chung 1 màu nền duy nhất để morph không lệch.
                fillColor: win.theme.expPanelBg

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
                PathLine { x: pill.w - pill.topRadius; y: pill.h - pill.bottomRadius }
                PathArc {
                    x: pill.w - pill.topRadius - pill.bottomRadius
                    y: pill.h
                    radiusX: pill.bottomRadius
                    radiusY: pill.bottomRadius
                    direction: PathArc.Clockwise
                }
                PathLine { x: pill.topRadius + pill.bottomRadius; y: pill.h }
                PathArc {
                    x: pill.topRadius
                    y: pill.h - pill.bottomRadius
                    radiusX: pill.bottomRadius
                    radiusY: pill.bottomRadius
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

        // Khối bar gọn (old / island): ghim theo bề rộng thu gọn để lúc đóng CC
        // các icon hiện lại đúng chỗ. Khi CC mở thì mờ nhanh rồi ẩn.
        Row {
            id: compactContent

            visible: !win.fullWidthPreset
            x: (Math.min(pill.w, pill.collapsedW) - width) / 2
            y: Math.round((win.theme.barH - height) / 2) - (1 - pill.enterT) * 5
            transformOrigin: Item.Center
            scale: 0.90 + 0.10 * pill.enterT
            readonly property real barReveal: 1 - Math.max(0, Math.min(1,
                (pill.w - pill.collapsedW) / Math.max(1, pill.collapsedW * 0.16)))
            opacity: (win.ccOpen ? Math.max(0, 1 - pill.openT * 6) : barReveal)
                * pill.enterT
            enabled: opacity > 0.05

            // Chỉ 1 bar sống tại một thời điểm để cava không chạy trùng 2 process.
            Loader {
                active: !win.fullWidthPreset
                sourceComponent: win.preset === "old" ? oldBarComponent : islandBarComponent
            }
        }

        // Utility: pill gọn căn giữa, nội dung chia khoảng cách đều trong bar.
        // Khi CC mở, nội dung bar mờ nhanh rồi pill co lại thành panel CC.
        Item {
            id: utilityContent

            visible: win.utilityPreset
            x: 18
            y: 0
            width: Math.max(0, pill.w - 36)
            height: win.theme.barH
            transformOrigin: Item.Center
            scale: 0.985 + 0.015 * pill.enterT
            opacity: (win.ccOpen
                ? Math.max(0, 1 - pill.openT * 8)
                : Math.max(0, 1 - pill.openT * 6)) * pill.enterT
            enabled: opacity > 0.05

            Loader {
                id: utilityBarLoader
                anchors.fill: parent
                active: win.utilityPreset
                sourceComponent: utilityBarComponent
            }
        }

        // Style 4: full-width, nội dung 3 cụm trái/giữa/phải.
        Item {
            id: style4Content

            visible: win.style4Preset
            x: 0
            y: 0
            width: pill.w
            height: win.theme.barH
            opacity: (win.ccOpen
                ? Math.max(0, 1 - pill.openT * 8)
                : Math.max(0, 1 - pill.openT * 6)) * pill.enterT
            enabled: opacity > 0.05

            Loader {
                anchors.fill: parent
                active: win.style4Preset
                sourceComponent: style4BarComponent
            }
        }

        // Control Center duy nhất (bản expressive gọn), trồi ra từ trong đảo.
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
            y: 0
            readonly property real contentT: Math.max(0, Math.min(1,
                (pill.openT - 0.25) / 0.65))
            opacity: win.ccOpen
                ? contentT
                : Math.max(0, Math.min(1, (pill.openT - 0.45) / 0.55))
            visible: pill.h > win.theme.barH + 2
            layer.enabled: pill.openT > 0.01 && pill.openT < 0.99
            topCornerRadius: pill.topRadius > 2 ? pill.topRadius : 0
        }
    }
}
