import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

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

    readonly property color tempColor: tempC >= 75
        ? theme.colRed
        : (tempC >= 60 ? theme.colOrange : theme.colAmber)
    readonly property string tempState: tempC >= 75
        ? "hot"
        : (tempC >= 60 ? "warm" : "cool")

    readonly property color batteryColor: !hasBattery
        ? theme.colTeal
        : (charging
            ? theme.colBlue
            : (batteryPct <= 15 ? theme.colRed : theme.colSage))
    readonly property string batteryStatus: !hasBattery
        ? "AC Power"
        : (charging ? "Charging" : (fullyCharged ? "Full" : "Discharging"))
    readonly property string profileLabel: profileName === "power-saver"
        ? "Eco"
        : (profileName === "performance" ? "Max" : "Balanced")

    width: 216
    spacing: 10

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
                        }
                        stats.prevCpuTotal = tot
                        stats.prevCpuIdle = idle
                    }
                    stats.cpuFreq = p[1] || ""
                    stats.ramPct = Math.max(0, Math.min(100, parseInt(p[2]) || 0))
                    stats.ramDetail = p[3] || ""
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

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            Rectangle {
                width: 6
                height: 6
                radius: 3
                color: stats.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "SYSTEM"
                color: stats.theme.colMuted
                font.family: stats.theme.fontFamily
                font.pixelSize: 9
                font.bold: true
                font.letterSpacing: 2
            }
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "LIVE"
            color: stats.theme.colMuted
            opacity: 0.55
            font.family: stats.theme.fontFamily
            font.pixelSize: 8
            font.bold: true
            font.letterSpacing: 1.5
        }
    }

    // ── CPU / RAM / TEMP ───────────────────────────────────────────────────
    Column {
        width: parent.width
        spacing: 8

        StatCard {
            width: parent.width
            theme: stats.theme
            icon: "󰻠"
            label: "CPU"
            value: stats.cpuPct + "%"
            detail: stats.cpuFreq !== "" ? ("avg " + stats.cpuFreq) : "—"
            pct: stats.cpuPct
            accent: stats.theme.colBlue
        }

        StatCard {
            width: parent.width
            theme: stats.theme
            icon: "󰍛"
            label: "RAM"
            value: stats.ramPct + "%"
            detail: stats.ramDetail !== "" ? stats.ramDetail : "—"
            pct: stats.ramPct
            accent: stats.theme.colPurple
        }

        StatCard {
            width: parent.width
            theme: stats.theme
            icon: "󰔏"
            label: "TEMP"
            value: stats.tempC + "°C"
            detail: stats.tempState
            pct: Math.min(100, Math.max(0, stats.tempC))
            accent: stats.tempColor
        }
    }

    // ── Power profile ──────────────────────────────────────────────────────
    Rectangle {
        width: parent.width
        height: 58
        radius: stats.theme.radiusCard
        color: stats.theme.colSoft
        border.width: stats.theme.expressiveStyle ? 0 : 1
        border.color: stats.theme.colBorder

        Column {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5

            Item {
                width: parent.width
                height: 11

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "POWER"
                    color: stats.theme.colMuted
                    font.family: stats.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 1.2
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: stats.profileLabel.toUpperCase()
                    color: stats.theme.colTeal
                    font.family: stats.theme.fontFamily
                    font.pixelSize: 8
                    font.bold: true
                    font.letterSpacing: 0.8
                }
            }

            // Expressive: segmented nằm trên well tối, mục chọn là pill pale-blue
            // giống control phân đoạn trong video. Classic giữ 3 nút màu như cũ.
            Rectangle {
                width: parent.width
                height: stats.theme.expressiveStyle ? 26 : 24
                radius: stats.theme.expressiveStyle ? height / 2 : 0
                color: stats.theme.expressiveStyle ? stats.theme.colWell : "transparent"

                Row {
                    anchors.fill: parent
                    anchors.margins: stats.theme.expressiveStyle ? 2 : 0
                    spacing: stats.theme.expressiveStyle ? 2 : 5

                    Repeater {
                        model: [
                            { key: "power-saver", label: "ECO", col: stats.theme.colSage },
                            { key: "balanced", label: "BAL", col: stats.theme.colBlue },
                            { key: "performance", label: "MAX", col: stats.theme.colAmber }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isSel: stats.profileName === modelData.key
                            readonly property bool exp: stats.theme.expressiveStyle

                            width: (parent.width - (exp ? 4 : 10)) / 3
                            height: parent.height
                            radius: exp ? height / 2 : 7
                            color: isSel
                                ? (exp
                                    ? stats.theme.colAccentSoft
                                    : Qt.rgba(modelData.col.r, modelData.col.g,
                                        modelData.col.b, 0.16))
                                : (exp
                                    ? (segMouse.containsMouse ? stats.theme.colHover : "transparent")
                                    : (segMouse.containsMouse ? stats.theme.colHover : "transparent"))
                            border.width: exp ? 0 : 1
                            border.color: isSel ? modelData.col : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: isSel
                                    ? (exp
                                        ? stats.theme.onAccentSoft
                                        : modelData.col)
                                    : stats.theme.colMuted
                                font.family: stats.theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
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
        }
    }

    // ── Battery ────────────────────────────────────────────────────────────
    // Expressive: hero card gradient xanh kiểu thẻ Battery trong video
    // (số % lớn bên trái, chip icon tròn bên phải, thanh mảnh phía dưới).
    Rectangle {
        width: parent.width
        height: stats.theme.expressiveStyle ? 78 : 50
        radius: stats.theme.radiusCard
        color: stats.theme.colSoft
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: stats.theme.expressiveStyle
                    ? stats.theme.mixColor(stats.theme.colSoft, stats.batteryColor, 0.62)
                    : stats.theme.colSoft
            }
            GradientStop {
                position: 1.0
                color: stats.theme.expressiveStyle
                    ? stats.theme.mixColor(stats.theme.colWell, stats.batteryColor, 0.34)
                    : stats.theme.colSoft
            }
        }
        border.width: stats.theme.expressiveStyle ? 0 : 1
        border.color: stats.theme.colBorder

        Column {
            anchors.fill: parent
            anchors.margins: stats.theme.expressiveStyle ? 12 : 10
            spacing: stats.theme.expressiveStyle ? 7 : 6

            Item {
                width: parent.width
                height: stats.theme.expressiveStyle ? 40 : 16

                // Bố cục hero của style 2.
                Text {
                    visible: stats.theme.expressiveStyle
                    anchors.left: parent.left
                    anchors.top: parent.top
                    text: stats.batteryStatus
                    color: stats.theme.colFg
                    opacity: 0.84
                    font.family: stats.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                }

                Text {
                    visible: stats.theme.expressiveStyle
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    text: stats.hasBattery ? stats.batteryPct + "%" : "AC"
                    color: stats.theme.colFg
                    font.family: stats.theme.fontFamily
                    font.pixelSize: 23
                    font.bold: true
                }

                Rectangle {
                    visible: stats.theme.expressiveStyle
                    width: 36
                    height: 36
                    radius: 18
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.rgba(1, 1, 1, 0.20)

                    Text {
                        anchors.centerIn: parent
                        text: stats.batteryIcon
                        color: stats.theme.colFg
                        font.family: stats.theme.fontFamily
                        font.pixelSize: 17
                    }
                }

                // Bố cục gốc của style 1.
                Row {
                    visible: !stats.theme.expressiveStyle
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: stats.batteryIcon
                        color: stats.batteryColor
                        font.family: stats.theme.fontFamily
                        font.pixelSize: 13
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: stats.batteryStatus
                        color: stats.batteryColor
                        font.family: stats.theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                    }
                }

                Text {
                    visible: !stats.theme.expressiveStyle
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: stats.hasBattery ? stats.batteryPct + "%" : "AC"
                    color: stats.theme.colFg
                    font.family: stats.theme.fontFamily
                    font.pixelSize: stats.theme.fsMd
                    font.bold: true
                }
            }

            Rectangle {
                width: parent.width
                height: stats.theme.expressiveStyle ? 7 : 5
                radius: height / 2
                color: stats.theme.expressiveStyle
                    ? Qt.rgba(1, 1, 1, 0.22)
                    : stats.theme.colBg

                Rectangle {
                    width: parent.width * (stats.hasBattery
                        ? Math.max(0, Math.min(100, stats.batteryPct)) / 100
                        : 1)
                    height: parent.height
                    radius: height / 2
                    color: stats.theme.expressiveStyle
                        ? stats.theme.colFg
                        : stats.batteryColor

                    Behavior on width {
                        NumberAnimation {
                            duration: 450
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }

    // ── App tray ───────────────────────────────────────────────────────────
    SystemTrayModule {
        id: trayModule
        width: parent.width
        theme: stats.theme
        anchorWindow: stats.anchorWindow
    }
}
