import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Shapes

Column {
    id: stats

    required property var theme
    required property bool active
    required property var anchorWindow

    property int cpuPct: 0
    property string cpuFreq: ""
    property int ramPct: 0
    property string ramDetail: ""
    property int tempC: 0
    property string profileName: "balanced"
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0
    property var cpuHist: []
    property var ramHist: []

    readonly property var bat: UPower.displayDevice
    readonly property bool hasBattery: bat !== null && bat !== undefined
    readonly property int batteryPct: hasBattery && bat.percentage !== undefined
        ? Math.round(bat.percentage * 100)
        : 0
    readonly property bool charging: hasBattery
        ? (bat.state === UPowerDeviceState.Charging)
        : false
    readonly property bool fullyCharged: hasBattery
        ? (bat.state === UPowerDeviceState.FullyCharged)
        : false
    readonly property string batteryIcon: !hasBattery
        ? ""
        : (charging
            ? ""
            : (batteryPct > 60 ? "" : (batteryPct > 25 ? "" : "")))
    readonly property bool trayMenuOpen: trayModule.anyMenuOpen
    readonly property color accent: theme.colTeal

    width: 224
    spacing: 12

    function pushHist(arr, val) {
        var next = arr ? arr.slice() : []
        next.push(val)
        if (next.length > 24) next.shift()
        return next
    }

    function setProfile(p) {
        if (profileName === p)
            return
        profileName = p
        profileSetProc.exec(["powerprofilesctl", "set", p])
    }

    onActiveChanged: {
        if (active && !statsProc.running)
            statsProc.running = true
    }

    Process {
        id: statsProc
        command: ["sh", "-c",
            "cpu=$(awk '/^cpu / {idle=$5+$6; tot=0; for(i=2;i<=NF;i++) tot+=$i; print tot, idle}' /proc/stat); " +
            "freq=$(awk '{f+=$1; n++} END{if(n>0) printf \"%.1fG\", (f/n)/1000000}' /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null); " +
            "ram=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{if(t>0) printf \"%d|%.1f/%.0fG\", ((t-a)/t)*100, (t-a)/1048576, t/1048576; else print \"0|0/0G\"}' /proc/meminfo); " +
            "temp=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | awk '{m=$1/1000; if(m>max)max=m} END{printf \"%d\", max}'); " +
            "prof=$(powerprofilesctl get 2>/dev/null || echo \"\"); " +
            "echo \"${cpu}|${freq}|${ram}|${temp:-0}|${prof}\""
        ]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split("|")
                if (p.length >= 6) {
                    var cp = p[0].trim().split(/\s+/)
                    if (cp.length >= 2) {
                        var tot = parseFloat(cp[0]) || 0
                        var idle = parseFloat(cp[1]) || 0
                        if (stats.prevCpuTotal > 0 && tot > stats.prevCpuTotal) {
                            var dt = tot - stats.prevCpuTotal
                            var di = idle - stats.prevCpuIdle
                            stats.cpuPct = Math.max(0, Math.min(100, Math.round((1 - di / dt) * 100)))
                            stats.cpuHist = stats.pushHist(stats.cpuHist, stats.cpuPct)
                        }
                        stats.prevCpuTotal = tot
                        stats.prevCpuIdle = idle
                    }
                    stats.cpuFreq = p[1] || ""
                    stats.ramPct = Math.max(0, Math.min(100, parseInt(p[2]) || 0))
                    stats.ramDetail = p[3] || ""
                    stats.ramHist = stats.pushHist(stats.ramHist, stats.ramPct)
                    stats.tempC = parseInt(p[4]) || 0
                    if (p[5] && p[5].length > 0)
                        stats.profileName = p[5]
                }
            }
        }
    }

    Process { id: profileSetProc }

    Timer {
        interval: 1000
        running: stats.active
        repeat: true
        onTriggered: {
            if (!statsProc.running)
                statsProc.running = true
        }
    }

    // ── Header ─────────────────────────────────────────────────────────────
    Item {
        width: parent.width
        height: 16

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "SYSTEM"
            color: stats.theme.colMuted
            font.family: stats.theme.fontFamily
            font.pixelSize: stats.theme.fsSm
            font.bold: true
            font.letterSpacing: 2
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 3.5
            color: stats.accent
        }
    }

    // ── CPU / RAM + TEMP ───────────────────────────────────────────────────
    Row {
        width: parent.width
        spacing: 12

        Column {
            width: 170
            spacing: 12

            Repeater {
                model: [
                    { label: "CPU", sub: stats.cpuFreq, pct: stats.cpuPct, col: stats.theme.colBlue, hist: stats.cpuHist },
                    { label: "RAM", sub: stats.ramDetail, pct: stats.ramPct, col: stats.theme.colPurple, hist: stats.ramHist }
                ]

                delegate: Item {
                    id: metric
                    required property var modelData

                    property real animPct: modelData.pct

                    width: 170
                    height: 124

                    Behavior on animPct {
                        NumberAnimation {
                            duration: 700
                            easing.type: Easing.OutCubic
                        }
                    }

                    Canvas {
                        id: ringCanvas
                        anchors.centerIn: parent
                        width: 124
                        height: 124

                        property real pct: Math.min(100, Math.max(0, metric.animPct))
                        property var hist: metric.modelData.hist
                        onPctChanged: requestPaint()
                        onHistChanged: requestPaint()
                        Component.onCompleted: requestPaint()

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)

                            var cx = width / 2
                            var cy = height / 2
                            var ringCol = metric.modelData.col
                            var baseR = 50
                            var amp = 3.8
                            var waves = 16
                            var start = -Math.PI / 2
                            var full = Math.PI * 2
                            var usedSpan = full * (pct / 100)
                            var split = start + usedSpan

                            // 0. Mini sparkline nền mờ bên trong vòng tròn
                            if (hist && hist.length > 1) {
                                var gx0 = cx - 26
                                var gw = 52
                                var gy0 = cy + 22
                                var gh = 14
                                ctx.beginPath()
                                for (var h = 0; h < hist.length; h++) {
                                    var hx = gx0 + (gw * h / (hist.length - 1))
                                    var hy = gy0 - (gh * Math.min(100, Math.max(0, hist[h])) / 100)
                                    if (h === 0) ctx.moveTo(hx, hy)
                                    else ctx.lineTo(hx, hy)
                                }
                                ctx.lineWidth = 1.5
                                ctx.strokeStyle = Qt.rgba(ringCol.r, ringCol.g, ringCol.b, 0.35)
                                ctx.stroke()
                            }

                            // 1. Phần chưa sử dụng: vòng tròn phẳng
                            if (pct < 99.5) {
                                ctx.beginPath()
                                ctx.lineWidth = 3.5
                                ctx.lineCap = "round"
                                ctx.strokeStyle = stats.theme.colBorder
                                ctx.arc(cx, cy, baseR, split, start + full, false)
                                ctx.stroke()
                            }

                            // 2. Phần đang sử dụng: đường tròn ngoằn ngoèo
                            if (pct > 0.5) {
                                ctx.beginPath()
                                ctx.lineWidth = 4
                                ctx.lineCap = "round"
                                ctx.lineJoin = "round"
                                ctx.strokeStyle = ringCol
                                var steps = Math.max(24, Math.round(usedSpan * 40))
                                for (var i = 0; i <= steps; i++) {
                                    var a = start + (usedSpan * i / steps)
                                    var fade = Math.min(1, (a - start) / 0.12, (split - a) / 0.12)
                                    if (pct > 99.5) fade = 1
                                    var r = baseR + amp * Math.max(0, fade) * Math.sin(waves * (a - start))
                                    var px = cx + r * Math.cos(a)
                                    var py = cy + r * Math.sin(a)
                                    if (i === 0) ctx.moveTo(px, py)
                                    else ctx.lineTo(px, py)
                                }
                                ctx.stroke()
                            }
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -4
                        spacing: 1

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: metric.modelData.pct + "%"
                            color: stats.theme.colFg
                            font.family: stats.theme.fontFamily
                            font.pixelSize: 18
                            font.bold: true
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: metric.modelData.label
                            color: metric.modelData.col
                            font.family: stats.theme.fontFamily
                            font.pixelSize: stats.theme.fsXs
                            font.bold: true
                            font.letterSpacing: 1.4
                        }

                        Text {
                            visible: (metric.modelData.sub || "") !== ""
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: metric.modelData.sub || ""
                            color: stats.theme.colMuted
                            font.family: stats.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }
                }
            }
        }

        // Cột nhiệt độ
        Rectangle {
            id: tempCol

            readonly property color tempColor: stats.tempC >= 75
                ? stats.theme.colRed
                : (stats.tempC >= 60 ? stats.theme.colOrange : stats.theme.colAmber)

            width: 42
            height: 260
            radius: 14
            color: stats.theme.colSoft
            border.width: 1
            border.color: stats.theme.colBorder

            Item {
                anchors.fill: parent
                anchors.margins: 3
                clip: true

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(8, parent.height * Math.min(100, Math.max(0, stats.tempC)) / 100)
                    radius: 11
                    color: Qt.rgba(tempCol.tempColor.r, tempCol.tempColor.g, tempCol.tempColor.b, 0.35)

                    Rectangle {
                        anchors.top: parent.top
                        width: parent.width
                        height: 2
                        radius: 1
                        color: tempCol.tempColor
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: 600
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            Text {
                anchors.top: parent.top
                anchors.topMargin: 8
                anchors.horizontalCenter: parent.horizontalCenter
                text: stats.tempC + "°"
                color: tempCol.tempColor
                font.family: stats.theme.fontFamily
                font.pixelSize: stats.theme.fsSm
                font.bold: true
            }

            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 14
                text: "T\nE\nM\nP"
                horizontalAlignment: Text.AlignHCenter
                lineHeight: 13
                lineHeightMode: Text.FixedHeight
                color: stats.theme.colFg
                opacity: 0.72
                font.family: stats.theme.fontFamily
                font.pixelSize: 11
                font.bold: true
            }
        }
    }

    // ── Power profile ──────────────────────────────────────────────────────
    Rectangle {
        width: parent.width
        height: 36
        radius: 12
        color: stats.theme.colSoft
        border.width: 1
        border.color: stats.theme.colBorder

        Row {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 4

            Repeater {
                model: [
                    { key: "power-saver", label: "ECO", col: stats.theme.colSage },
                    { key: "balanced", label: "BAL", col: stats.theme.colBlue },
                    { key: "performance", label: "MAX", col: stats.theme.colAmber }
                ]

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isSel: stats.profileName === modelData.key

                    width: (parent.width - 8) / 3
                    height: parent.height
                    radius: 9
                    color: isSel
                        ? Qt.rgba(modelData.col.r, modelData.col.g, modelData.col.b, 0.18)
                        : (segMouse.containsMouse ? stats.theme.colHover : "transparent")
                    border.width: 1
                    border.color: isSel ? modelData.col : stats.theme.colBorder

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: isSel ? modelData.col : stats.theme.colMuted
                        font.family: stats.theme.fontFamily
                        font.pixelSize: stats.theme.fsSm
                        font.bold: isSel
                        font.letterSpacing: 0.8
                    }

                    MouseArea {
                        id: segMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: stats.setProfile(modelData.key)
                    }
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: stats.theme.colBorder
    }

    // ── Status: battery + system tray ─────────────────────────────────────
    Column {
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 72

            readonly property color batColor: !stats.hasBattery
                ? stats.theme.colTeal
                : (stats.charging
                    ? stats.theme.colBlue
                    : (stats.batteryPct <= 15 ? stats.theme.colRed : stats.theme.colSage))

            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    text: "STATUS"
                    color: stats.theme.colMuted
                    font.family: stats.theme.fontFamily
                    font.pixelSize: stats.theme.fsSm
                    font.bold: true
                    font.letterSpacing: 2
                }

                Text {
                    text: !stats.hasBattery
                        ? "AC Power"
                        : (stats.charging ? "Charging" : (stats.fullyCharged ? "Full" : "Discharging"))
                    color: parent.parent.batColor
                    font.family: stats.theme.fontFamily
                    font.pixelSize: stats.theme.fsXs
                    font.bold: true
                }

                Text {
                    text: trayModule.count + " tray"
                    color: stats.theme.colMuted
                    font.family: stats.theme.fontFamily
                    font.pixelSize: stats.theme.fsXs
                }
            }

            Item {
                id: batteryGauge
                property color batCol: parent.batColor
                property real animBat: stats.batteryPct

                Behavior on animBat {
                    NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
                }

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 72
                height: 72

                Shape {
                    anchors.centerIn: parent
                    width: 72
                    height: 72

                    ShapePath {
                        strokeWidth: 7
                        strokeColor: stats.theme.colBorder
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 36
                            centerY: 36
                            radiusX: 30
                            radiusY: 30
                            startAngle: 135
                            sweepAngle: 270
                        }
                    }

                    ShapePath {
                        strokeWidth: 7
                        strokeColor: stats.hasBattery && batteryGauge.animBat > 0.5
                            ? batteryGauge.batCol
                            : "transparent"
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap

                        PathAngleArc {
                            centerX: 36
                            centerY: 36
                            radiusX: 30
                            radiusY: 30
                            startAngle: 135
                            sweepAngle: 270 * Math.min(100, Math.max(0, batteryGauge.animBat)) / 100
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: stats.batteryIcon
                        color: batteryGauge.batCol
                        font.family: stats.theme.fontFamily
                        font.pixelSize: 13
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: stats.hasBattery ? stats.batteryPct + "%" : "AC"
                        color: stats.theme.colFg
                        font.family: stats.theme.fontFamily
                        font.pixelSize: stats.theme.fsLg
                        font.bold: true
                    }
                }
            }
        }

        SystemTrayModule {
            id: trayModule
            anchors.horizontalCenter: parent.horizontalCenter
            theme: stats.theme
            anchorWindow: stats.anchorWindow
        }
    }
}
