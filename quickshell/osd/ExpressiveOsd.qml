import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Shapes

// OSD cạnh phải kiểu video: đảo dính mép phải có tai lõm trên/dưới,
// chứa cả thanh Độ sáng (trên) và Âm lượng (dưới), morph ngang từ mép phải.
// Gọi qua IPC: qs ipc call osd volume <0-100> | brightness <0-100> | hide
PanelWindow {
    id: osdWin

    required property var theme

    property bool isOpen: false
    property string kind: "volume" // "volume" | "brightness"
    property int volPct: 50
    property int brightPct: 60
    property bool muted: false

    readonly property bool active: theme.expressiveStyle && isOpen
    readonly property int ear: 14
    readonly property int outerR: 16
    readonly property int panelW: 48
    readonly property int panelH: 232

    anchors {
        right: true
    }

    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-osd"

    implicitWidth: panelW + ear + 4
    implicitHeight: panelH + ear * 2
    color: "transparent"

    mask: Region {
        item: pill.w > 2 ? pill : null
    }

    function show(newKind, pct, isMuted) {
        kind = newKind
        var clamped = Math.max(0, Math.min(100, pct))
        if (newKind === "brightness") {
            brightPct = clamped
        } else {
            volPct = clamped
            muted = !!isMuted
        }
        isOpen = true
        hideTimer.restart()
    }

    IpcHandler {
        target: "osd"

        function volume(pct: int): void { osdWin.show("volume", pct, false) }
        function volumeMuted(pct: int, isMuted: bool): void { osdWin.show("volume", pct, isMuted) }
        function brightness(pct: int): void { osdWin.show("brightness", pct, false) }
        function hide(): void { osdWin.isOpen = false }
    }

    Timer {
        id: hideTimer
        interval: 2000
        repeat: false
        onTriggered: osdWin.isOpen = false
    }

    Item {
        id: pill

        property real openT: osdWin.active ? 1 : 0
        Behavior on openT {
            NumberAnimation {
                duration: osdWin.active ? 260 : 210
                easing.type: Easing.OutQuint
            }
        }

        readonly property real w: (osdWin.panelW + osdWin.ear) * openT
        readonly property real h: osdWin.panelH + osdWin.ear * 2

        width: w
        height: h
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: w > 1
        clip: true

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: osdWin.theme.expPanelBg

                startX: pill.w
                startY: 0

                // Tai lõm trên ở mép phải
                PathArc {
                    x: Math.max(0, pill.w - osdWin.ear)
                    y: osdWin.ear
                    radiusX: osdWin.ear
                    radiusY: osdWin.ear
                    direction: PathArc.Clockwise
                }
                PathLine { x: osdWin.outerR; y: osdWin.ear }
                PathArc {
                    x: 0
                    y: osdWin.ear + osdWin.outerR
                    radiusX: osdWin.outerR
                    radiusY: osdWin.outerR
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: 0; y: pill.h - osdWin.ear - osdWin.outerR }
                PathArc {
                    x: osdWin.outerR
                    y: pill.h - osdWin.ear
                    radiusX: osdWin.outerR
                    radiusY: osdWin.outerR
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: Math.max(0, pill.w - osdWin.ear); y: pill.h - osdWin.ear }
                // Tai lõm dưới ở mép phải
                PathArc {
                    x: pill.w
                    y: pill.h
                    radiusX: osdWin.ear
                    radiusY: osdWin.ear
                    direction: PathArc.Clockwise
                }
                PathLine { x: pill.w; y: 0 }
            }
        }

        Column {
            x: 8
            y: osdWin.ear + 10
            width: osdWin.panelW - 14
            height: osdWin.panelH - 20
            spacing: 7
            opacity: Math.max(0, Math.min(1, (pill.openT - 0.25) / 0.65))

            // ── Thanh Độ sáng (trên) ──────────────────────────────────────
            Rectangle {
                width: parent.width
                height: Math.floor((parent.height - 34) / 2)
                radius: width / 2
                color: osdWin.theme.colSoft
                clip: true

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * Math.max(0, Math.min(100, osdWin.brightPct)) / 100
                    radius: width / 2
                    color: osdWin.kind === "brightness"
                        ? osdWin.theme.accent
                        : osdWin.theme.mixColor(osdWin.theme.colSoft, osdWin.theme.accent, 0.55)
                    Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    text: "󰃠"
                    color: osdWin.brightPct > 28
                        ? osdWin.theme.onColor(osdWin.theme.accent)
                        : osdWin.theme.colFg
                    font.family: osdWin.theme.fontFamily
                    font.pixelSize: 12
                }
            }

            // ── Badge % ở giữa (giống hình tròn 55 trong video) ───────────
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 24
                height: 20
                radius: 10
                color: osdWin.theme.colSoft

                Text {
                    anchors.centerIn: parent
                    text: osdWin.kind === "brightness"
                        ? String(osdWin.brightPct)
                        : (osdWin.muted ? "M" : String(osdWin.volPct))
                    color: osdWin.theme.colFg
                    font.family: osdWin.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                }
            }

            // ── Thanh Âm lượng (dưới) ─────────────────────────────────────
            Rectangle {
                width: parent.width
                height: parent.height - Math.floor((parent.height - 34) / 2) - 34
                radius: width / 2
                color: osdWin.theme.colSoft
                clip: true

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: parent.height * (osdWin.muted ? 0 : Math.max(0, Math.min(100, osdWin.volPct)) / 100)
                    radius: width / 2
                    color: osdWin.muted
                        ? osdWin.theme.colMuted
                        : (osdWin.kind === "volume"
                            ? osdWin.theme.accent
                            : osdWin.theme.mixColor(osdWin.theme.colSoft, osdWin.theme.accent, 0.55))
                    Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    text: osdWin.muted ? "" : (osdWin.volPct > 50 ? "" : "")
                    color: !osdWin.muted && osdWin.volPct > 28
                        ? osdWin.theme.onColor(osdWin.theme.accent)
                        : osdWin.theme.colFg
                    font.family: osdWin.theme.fontFamily
                    font.pixelSize: 12
                }
            }
        }
    }
}
