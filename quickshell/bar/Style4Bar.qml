import Quickshell
import Quickshell.Hyprland
import QtQuick

// Style 4: thanh bar full-width mảnh, nền tối, 3 cụm trái / giữa / phải
// theo mẫu monolith: workspace + media + stats · giờ/ngày/thời tiết · status + âm lượng.
Item {
    id: root

    required property var theme
    required property var cc
    required property var notifManager
    required property var launcher
    property var themeMenu: null
    property var settingsMenu: null

    readonly property color iconColor: root.theme.mixColor(
        root.theme.colFg, root.theme.colMuted, 0.18)
    readonly property color accentSoft: root.theme.mixColor(
        root.theme.colFg, root.theme.accent, 0.38)
    readonly property color sepColor: Qt.rgba(1, 1, 1, 0.14)
    readonly property color buttonBg: root.theme.mixColor(
        root.theme.expPanelBg, root.theme.colFg, 0.10)
    readonly property color buttonHover: root.theme.mixColor(
        root.theme.expPanelBg, root.theme.colFg, 0.20)
    readonly property color frameBg: root.theme.mixColor(
        root.theme.expPanelBg, root.theme.colFg, 0.06)
    readonly property color frameBorder: root.theme.mixColor(
        root.theme.expPanelBg, root.theme.colFg, 0.15)

    // Tuỳ chọn trong Settings → Bar style → Style 4.
    readonly property bool frameOn: root.theme.style4FrameOn
    readonly property int iconPx: root.theme.style4IconSize
    readonly property bool buttonWs: root.theme.style4WorkspaceMode === "button"
    readonly property real frameH: Math.max(20, Math.min(root.height - 3,
        root.iconPx + 14))

    // --- Đồng hồ / ngày ---
    property var now: new Date()

    readonly property string hourText: Qt.formatTime(root.now, "HH")
    readonly property string minuteText: Qt.formatTime(root.now, "mm")
    readonly property string dayText: ("0" + root.now.getDate()).slice(-2)

    function weekdayShort(date) {
        if (root.theme.language === "vi")
            return root.theme.weekdayLabels[date.getDay()].toUpperCase()
        return root.theme.weekdayLong[date.getDay()].substring(0, 3).toUpperCase()
    }

    function monthShort(date) {
        if (root.theme.language === "vi")
            return "T" + (date.getMonth() + 1)
        return root.theme.monthNames[date.getMonth()].substring(0, 3).toUpperCase()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // --- Workspace dots / buttons (10 slot cố định như bản Style 4 cũ) ---
    readonly property int focusedWorkspace: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int workspaceCount: Math.min(16, Math.max(10, root.focusedWorkspace))

    function focusWorkspace(id) {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
        else
            Hyprland.dispatch("workspace " + id)
    }

    // --- Media ---
    readonly property var player: root.cc.activePlayer
    readonly property bool playing: root.player ? !!root.player.isPlaying : false
    property int tick: 0

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.tick = (root.tick + 1) % 100000
    }

    function formatTime(value) {
        var seconds = Number(value)
        if (!isFinite(seconds) || seconds < 0)
            seconds = 0
        seconds = Math.floor(seconds)
        return ("0" + Math.floor(seconds / 60)).slice(-2)
            + ":" + ("0" + (seconds % 60)).slice(-2)
    }

    readonly property string mediaTime: {
        root.tick
        if (!root.player)
            return "00:00 / 00:00"
        var pos = root.player.positionSupported ? root.player.position : 0
        var len = root.player.lengthSupported ? root.player.length : 0
        return formatTime(pos) + " / " + formatTime(len)
    }

    component RoundButton: Item {
        id: btn

        property string glyph: ""
        property int box: 18
        property bool active: true

        signal clicked()

        width: box
        height: box
        opacity: active ? 1 : 0.38

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: mouse.containsMouse && btn.active
                ? root.buttonHover
                : root.buttonBg
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: root.theme.mixColor(root.theme.colFg, root.theme.colMuted, 0.12)
            font.family: root.theme.fontFamily
            font.pixelSize: Math.max(9, Math.round(btn.box * 0.48))
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: btn.active
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component GlyphButton: Item {
        id: gb

        property string glyph: ""
        property color tint: root.iconColor
        property int box: root.iconPx + 6

        signal clicked()

        width: box
        height: box

        Rectangle {
            anchors.centerIn: parent
            width: gb.box - 1
            height: gb.box - 1
            radius: width / 2
            color: mouse.containsMouse
                ? root.buttonHover
                : (root.frameOn ? root.buttonBg : "transparent")
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            anchors.centerIn: parent
            text: gb.glyph
            color: mouse.containsMouse ? root.theme.colFg : gb.tint
            font.family: root.theme.fontFamily
            font.pixelSize: root.iconPx
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: gb.clicked()
        }
    }

    // ── Cụm trái: workspace · media · stats ─────────────────────────
    Item {
        id: leftCluster

        readonly property real padX: root.frameOn ? 10 : 0

        anchors.left: parent.left
        anchors.leftMargin: root.frameOn ? 12 : 18
        anchors.verticalCenter: parent.verticalCenter
        width: leftGroup.width + padX * 2
        height: root.frameOn ? root.frameH : leftGroup.height

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.frameOn ? root.frameBg : "transparent"
            border.width: root.frameOn ? 1 : 0
            border.color: root.frameBorder
        }

        Row {
            id: leftGroup

            anchors.centerIn: parent
            spacing: 12

            // Workspace: núm chấm (như 3 style đầu) hoặc nút pill to (Style 4).
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.buttonWs ? 3 : 0

                Repeater {
                    model: root.workspaceCount

                    delegate: Item {
                        id: wsSlot

                        required property int index
                        readonly property bool active: root.focusedWorkspace === index + 1
                        readonly property bool hovered: wsArea.containsMouse

                        width: root.buttonWs ? (active ? 24 : 18) : 8
                        height: 20
                        Behavior on width {
                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                        }

                        // Nút pill to: số workspace, pill active giãn rộng.
                        Rectangle {
                            visible: root.buttonWs
                            anchors.centerIn: parent
                            width: parent.width
                            height: 18
                            radius: 9
                            color: wsSlot.active
                                ? root.accentSoft
                                : (wsSlot.hovered
                                    ? root.buttonHover
                                    : root.buttonBg)
                            Behavior on color { ColorAnimation { duration: 140 } }

                            Text {
                                anchors.centerIn: parent
                                text: wsSlot.index + 1
                                color: wsSlot.active
                                    ? root.theme.colBg
                                    : (wsSlot.hovered
                                        ? root.theme.colFg
                                        : root.theme.mixColor(root.theme.colFg,
                                            root.theme.colMuted, 0.20))
                                font.family: root.theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }

                        // Núm chấm: pill đứng cho workspace đang focus.
                        Rectangle {
                            visible: !root.buttonWs
                            anchors.centerIn: parent
                            width: wsSlot.active ? 5 : (wsSlot.hovered ? 4 : 3)
                            height: wsSlot.active ? 14 : (wsSlot.hovered ? 6 : 3)
                            radius: width / 2
                            color: wsSlot.active
                                ? root.accentSoft
                                : (wsSlot.hovered
                                    ? root.theme.colFg
                                    : Qt.rgba(1, 1, 1, 0.30))
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        MouseArea {
                            id: wsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.focusWorkspace(wsSlot.index + 1)
                        }
                    }
                }
            }

            // Media: bìa + tên/thời lượng + prev/pause/next.
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Rectangle {
                    width: 18
                    height: 18
                    radius: 4
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    color: root.theme.mixColor(root.theme.colSoft, root.theme.accent, 0.28)

                    Image {
                        id: artImage
                        anchors.fill: parent
                        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !artImage.visible
                        text: "󰝚"
                        color: root.theme.onColor(root.theme.mixColor(
                            root.theme.colSoft, root.theme.accent, 0.28))
                        font.family: root.theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                Column {
                    width: 58
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.player && root.player.trackTitle
                            ? root.player.trackTitle
                            : (root.theme.language === "vi" ? "Không phát" : "No media")
                        color: root.player ? root.theme.colFg : root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 8
                        font.bold: true
                    }

                    Text {
                        text: root.mediaTime
                        color: root.theme.mixColor(root.theme.colMuted, root.theme.colFg, 0.10)
                        font.family: root.theme.fontFamily
                        font.pixelSize: 6
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    RoundButton {
                        box: Math.max(17, root.iconPx + 2)
                        glyph: "󰒮"
                        active: !!root.player && root.player.canGoPrevious
                        onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                    }

                    RoundButton {
                        box: Math.max(19, root.iconPx + 4)
                        glyph: root.playing ? "󰏤" : "󰐊"
                        active: !!root.player && root.player.canTogglePlaying
                        onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
                    }

                    RoundButton {
                        box: Math.max(17, root.iconPx + 2)
                        glyph: "󰒭"
                        active: !!root.player && root.player.canGoNext
                        onClicked: if (root.player && root.player.canGoNext) root.player.next()
                    }
                }
            }

            BarStats {
                theme: root.theme
                cc: root.cc
                labeled: true
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ── Cụm giữa: giờ · ngày · thời tiết ────────────────────────────
    Item {
        id: centerCluster

        readonly property real padX: root.frameOn ? 10 : 0

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: centerGroup.width + padX * 2
        height: root.frameOn ? root.frameH : centerGroup.height

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.frameOn ? root.frameBg : "transparent"
            border.width: root.frameOn ? 1 : 0
            border.color: root.frameBorder
        }

        Row {
            id: centerGroup

            anchors.centerIn: parent
            spacing: 7

            // Giờ: HH lớn hơn MM, cùng baseline (RichText để căn baseline).
            Text {
                id: clockText
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.RichText
                font.family: root.theme.fontFamily
                font.bold: true
                text: "<span style=\"font-size:14px; color:"
                    + root.accentSoft.toString() + ";\">" + root.hourText + "</span>"
                    + "<span style=\"font-size:10px; color:"
                    + root.theme.colFg.toString() + ";\">" + root.minuteText + "</span>"
            }

            Rectangle {
                width: 1
                height: 10
                radius: 0.5
                color: Qt.rgba(1, 1, 1, 0.10)
                anchors.verticalCenter: parent.verticalCenter
            }

            // Ngày: số lớn + thứ/tháng xếp 2 dòng.
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.dayText
                    color: root.theme.colFg
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -1

                    Text {
                        text: root.weekdayShort(root.now)
                        color: root.theme.colFg
                        font.family: root.theme.fontFamily
                        font.pixelSize: 5
                        font.bold: true
                        font.letterSpacing: 0.4
                    }

                    Text {
                        text: root.monthShort(root.now)
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 5
                        font.bold: true
                        font.letterSpacing: 0.4
                    }
                }
            }

            BarWeather {
                theme: root.theme
                cc: root.cc
                compact: true
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ── Cụm phải: status icons · âm lượng ───────────────────────────
    Item {
        id: rightCluster

        readonly property real padX: root.frameOn ? 10 : 0

        anchors.right: parent.right
        anchors.rightMargin: root.frameOn ? 8 : 8
        anchors.verticalCenter: parent.verticalCenter
        width: rightGroup.width + padX * 2
        height: root.frameOn ? root.frameH : rightGroup.height

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.frameOn ? root.frameBg : "transparent"
            border.width: root.frameOn ? 1 : 0
            border.color: root.frameBorder
        }

        Row {
            id: rightGroup

            anchors.centerIn: parent
            spacing: 6

            GlyphButton {
                glyph: root.notifManager.dndOn ? "󰂛" : "󰂚"
                tint: root.notifManager.dndOn ? root.theme.colRed : root.iconColor
                onClicked: root.cc.openDetail("notifications")

                Rectangle {
                    visible: root.notifManager.count > 0
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 1
                    width: 4
                    height: 4
                    radius: 2
                    color: root.theme.accent
                }
            }

            GlyphButton {
                glyph: "󰍉"
                onClicked: if (root.launcher) root.launcher.toggle()
            }

            // Vòng màu (theme/colors).
            Item {
                id: themeButton
                width: root.iconPx + 6
                height: root.iconPx + 6
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.centerIn: parent
                    width: root.iconPx + 5
                    height: root.iconPx + 5
                    radius: width / 2
                    color: ringArea.containsMouse
                        ? root.buttonHover
                        : (root.frameOn ? root.buttonBg : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Canvas {
                    anchors.centerIn: parent
                    width: root.iconPx
                    height: root.iconPx
                    opacity: ringArea.containsMouse ? 1 : 0.90
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var lw = Math.max(2, width * 0.135)
                        var cx = width / 2
                        var cy = height / 2
                        var r = width / 2 - lw / 2 - Math.max(1, width * 0.07)
                        var cols = ["#5dd39e", "#f2d24b", "#ef8f5a", "#e2577a", "#a56bff", "#4da3e0"]
                        ctx.lineWidth = lw
                        ctx.lineCap = "round"
                        for (var i = 0; i < cols.length; i++) {
                            var start = -Math.PI / 2 + i * (Math.PI * 2 / cols.length) + 0.14
                            var end = -Math.PI / 2 + (i + 1) * (Math.PI * 2 / cols.length) - 0.14
                            ctx.beginPath()
                            ctx.strokeStyle = cols[i]
                            ctx.arc(cx, cy, r, start, end)
                            ctx.stroke()
                        }
                    }
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }

                MouseArea {
                    id: ringArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.themeMenu) root.themeMenu.toggle()
                }
            }

            // Nút tròn lớn mở Control Center.
            Item {
                id: ccButton
                width: root.iconPx + 6
                height: root.iconPx + 6
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.centerIn: parent
                    width: root.iconPx + 2
                    height: root.iconPx + 2
                    radius: width / 2
                    color: ccArea.containsMouse
                        ? root.theme.mixColor(root.theme.colFg, root.theme.colMuted, 0.05)
                        : root.theme.mixColor(root.theme.colFg, root.theme.colMuted, 0.22)
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.round(root.iconPx * 0.38)
                    height: width
                    radius: width / 2
                    color: root.theme.colBg
                }

                MouseArea {
                    id: ccArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cc.toggle()
                }
            }

            GlyphButton {
                glyph: "󰒓"
                onClicked: if (root.settingsMenu) root.settingsMenu.toggle()
            }

            GlyphButton {
                glyph: "󰍹"
                onClicked: root.cc.openDetail("cast")
            }

            Rectangle {
                width: 1
                height: 12
                radius: 0.5
                color: root.sepColor
                anchors.verticalCenter: parent.verticalCenter
            }

            // Âm lượng: pill bo tròn giống nút slider trong ảnh; trái = mute, phải = Sound.
            Item {
                id: volGroup
                readonly property real padX: 8
                width: volRow.width + padX * 2
                height: Math.max(18, volRow.height + 4)
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: volArea.containsMouse
                        ? root.buttonHover
                        : (root.frameOn ? root.buttonBg : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Row {
                    id: volRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.cc.volMuted ? "󰖁" : "󰕾"
                        color: root.cc.volMuted ? root.theme.colMuted : root.accentSoft
                        font.family: root.theme.fontFamily
                        font.pixelSize: root.iconPx
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.cc.volMuted ? "0%" : (root.cc.volPct + "%")
                        color: root.theme.colFg
                        font.family: root.theme.fontFamily
                        font.pixelSize: Math.max(8, Math.round(root.iconPx * 0.62))
                        font.bold: true
                    }
                }

                MouseArea {
                    id: volArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.LeftButton)
                            root.cc.toggleMute()
                        else
                            root.cc.openDetail("sound")
                    }
                }
            }
        }
    }
}
