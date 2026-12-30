import Quickshell.Io
import QtQuick

// CPU / RAM / nhiệt độ gọn trên bar utility (mẫu 2).
// Bấm vào cụm này mở thẳng trang Battery/CPU trong Control Center.
Item {
    id: root

    required property var theme
    required property var cc

    // labeled: dạng chữ "CPU | 4%  RAM | 37%  TEMP | 49°" cho style 4.
    property bool labeled: false

    property int cpuPct: 0
    property int ramPct: 0
    property int tempC: 0
    property real prevCpuTotal: 0
    property real prevCpuIdle: 0

    implicitWidth: root.labeled
        ? labeledRow.implicitWidth
        : statRow.implicitWidth
    implicitHeight: root.labeled
        ? labeledRow.implicitHeight
        : statRow.implicitHeight

    readonly property var labeledItems: [
        { "label": "CPU", "value": root.cpuPct + "%" },
        { "label": "RAM", "value": root.ramPct + "%" },
        { "label": "TEMP", "value": root.tempC + "°" }
    ]

    Row {
        id: labeledRow
        visible: root.labeled
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Repeater {
            model: root.labeledItems

            delegate: Row {
                required property var modelData

                spacing: 4

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label
                    color: root.theme.mixColor(root.theme.colMuted, root.theme.colFg, 0.10)
                    font.family: root.theme.fontFamily
                    font.pixelSize: 8
                    font.bold: true
                    font.letterSpacing: 0.4
                }

                Rectangle {
                    width: 1
                    height: 9
                    radius: 0.5
                    color: Qt.rgba(1, 1, 1, 0.22)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.value
                    color: root.theme.colFg
                    font.family: root.theme.fontFamily
                    font.pixelSize: 8
                    font.bold: true
                }
            }
        }
    }

    component StatItem: Row {
        id: stat

        property string glyph: ""
        property string value: "—"
        property color tint: root.theme.colMuted

        spacing: 3

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.glyph
            color: stat.tint
            font.family: root.theme.fontFamily
            font.pixelSize: 11
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: stat.value
            color: root.theme.colFg
            font.family: root.theme.fontFamily
            font.pixelSize: 10
            font.bold: true
        }
    }

    Row {
        id: statRow
        visible: !root.labeled
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9

        StatItem {
            glyph: "󰍛"
            value: root.ramPct + "%"
            tint: root.theme.colPurple
        }

        StatItem {
            glyph: "󰻠"
            value: root.cpuPct + "%"
            tint: root.theme.colBlue
        }

        StatItem {
            glyph: "󰔏"
            value: root.tempC + "°"
            tint: root.tempC >= 75
                ? root.theme.colRed
                : (root.tempC >= 60 ? root.theme.colOrange : root.theme.colAmber)
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.cc.openDetail("battery")
    }

    Process {
        id: statsProc

        running: true
        command: ["sh", "-c",
            "cpu=$(awk '/^cpu /{idle=$5+$6;tot=0;for(i=2;i<=NF;i++)tot+=$i;print tot,idle}' /proc/stat); " +
            "ram=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{if(t>0)printf \"%d\",(t-a)*100/t;else print 0}' /proc/meminfo); " +
            "temp=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | awk '{m=$1/1000;if(m>max)max=m}END{printf \"%d\",max}'); " +
            "echo \"$cpu|$ram|${temp:-0}\""]

        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split("|")
                if (p.length < 3)
                    return

                var cp = p[0].trim().split(/\s+/)
                if (cp.length >= 2) {
                    var total = parseFloat(cp[0]) || 0
                    var idle = parseFloat(cp[1]) || 0
                    if (root.prevCpuTotal > 0 && total > root.prevCpuTotal) {
                        var dt = total - root.prevCpuTotal
                        var di = idle - root.prevCpuIdle
                        root.cpuPct = Math.max(0, Math.min(100,
                            Math.round((1 - di / dt) * 100)))
                    }
                    root.prevCpuTotal = total
                    root.prevCpuIdle = idle
                }

                root.ramPct = Math.max(0, Math.min(100, parseInt(p[1]) || 0))
                root.tempC = parseInt(p[2]) || 0
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            if (!statsProc.running)
                statsProc.running = true
        }
    }
}
