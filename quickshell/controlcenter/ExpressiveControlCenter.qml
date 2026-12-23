import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "../shared"

// Control Center bố cục theo video mẫu (chỉ dùng cho style "Giống video"):
// - Panel navy-đen #080f15 gọn (~400px), dính đỉnh màn hình, bo 2 góc dưới.
// - Header: đồng hồ lớn + thứ/ngày, pill người dùng, nút Cài đặt, nút đóng.
// - 6 pill bật/tắt (2 hàng × 3 cột): Wi-Fi, Bluetooth, Không làm phiền,
//   Ban đêm, Caffeine, OBS. Bật = pale-blue + chip navy; tắt = xám-xanh.
// - Hàng 3: pill Giao diện (mở ThemeMenu) + thẻ media tím có waveform + điều khiển.
// - Lưới 8×3 tile vuông bo tròn trên nền well hơi sáng hơn panel, hover teal.
Item {
    id: ccView

    required property var theme
    required property var cc

    // ── Token màu expressive lấy từ accent đang chọn (khớp bar) ────────
    readonly property color panelBg: theme.expPanelBg
    readonly property color gridWell: theme.mixColor(panelBg,
        Qt.rgba(1, 1, 1, 1), 0.07)
    readonly property color tileRest: theme.mixColor(theme.colRaised, theme.accent, 0.14)
    readonly property color tileLit: theme.mixColor(tileRest, theme.accent, 0.22)
    readonly property color tileHot: theme.expressiveDark
        ? theme.mixColor(panelBg, theme.accent, 0.26)
        : theme.mixColor(theme.colRaised, theme.accent, 0.55)
    readonly property color offPillBg: theme.mixColor(theme.colRaised,
        Qt.rgba(1, 1, 1, 1), 0.08)
    readonly property color offChipBg: theme.mixColor(theme.colRaised, theme.accent, 0.22)
    readonly property color mediaA: theme.mixColor(panelBg, theme.accent, 0.22)
    readonly property color mediaB: theme.mixColor(panelBg, theme.accent, 0.12)
    readonly property color mediaArt: theme.colAccentSoft
    readonly property color weatherPillBg: theme.mixColor(panelBg, theme.accent, 0.24)
    readonly property color weatherBlob: theme.colAccentSoft
    readonly property color mediaInkFaint: Qt.rgba(1, 1, 1, 0.14)
    readonly property color tileInk: theme.colFg
    readonly property color giftBlobBg: theme.mixColor(theme.colRaised, theme.accent, 0.26)
    readonly property color catPillBg: theme.mixColor(theme.colRaised,
        Qt.rgba(1, 1, 1, 1), 0.06)
    readonly property bool gameModeOn: cc.powerProfile === "performance"

    property date now: new Date()
    property string hoveredKey: ""

    // ── Trang chi tiết trong CC (bấm mũi tên trên pill) ───────────────
    property string detailKey: ""          // "", "wifi", "bluetooth", "sound", "night", "game"
    property string lastDetailKey: ""      // giữ nội dung trang cũ khi đang fade-out về trang chính
    onDetailKeyChanged: {
        if (detailKey !== "")
            lastDetailKey = detailKey
    }
    property var wifiNets: []              // [{ssid, signal, security, inUse}]
    property var btDevices: []             // [{name, mac, connected}]
    property string btConnectedMacs: ""
    property string wifiBusy: ""           // SSID đang kết nối
    property int nightTemp: 4200           // nhiệt độ màu hyprsunset (K)

    // Số liệu cho menu pin (Battery): CPU / RAM / GPU + thông tin pin.
    property int cpuPct: 0
    property int cpuCores: 0
    property int ramPct: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property int gpuPct: -1
    property int batPct: -1
    property string batStatus: ""
    property int batHealth: -1
    property int batCycles: -1
    property real batWatts: -1
    readonly property int batteryPercent: batPct >= 0 ? batPct : cc.batteryPct

    // Toàn bộ khối CC (đặt y=0 trong Bar.qml) khớp panel video 400×369:
    // header 52 · 3 hàng pill 44 (cách 5) · lưới tile 155.
    x: 0
    y: 0
    width: cc.panelWidth
    implicitHeight: (ccView.detailKey === ""
        ? expBody.implicitHeight
        : detailBody.implicitHeight + 8) + 6

    // Công tắc nhỏ dùng ở header trang chi tiết.
    component PillSwitch: Rectangle {
        id: sw
        property var theme: null
        property bool checked: false
        signal toggled()

        width: 42
        height: 24
        radius: 12
        color: checked
            ? (theme ? theme.accent : "#4f8ff7")
            : (theme ? theme.mixColor(theme.colRaised, Qt.rgba(1, 1, 1, 1), 0.08)
                : "#333")

        Behavior on color { ColorAnimation { duration: 130 } }

        Rectangle {
            width: 18
            height: 18
            radius: 9
            y: 3
            x: sw.checked ? sw.width - width - 3 : 3
            color: sw.checked && sw.theme ? sw.theme.onColor(sw.theme.accent) : "#ffffff"
            Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sw.toggled()
        }
    }

    // Vòng tròn % dùng trong menu pin (CPU / RAM / GPU).
    component RingGauge: Item {
        id: gauge
        property var theme: null
        property real value: 0
        property string text: "0%"
        property color ringTint: "transparent"

        width: 50
        height: 50

        Canvas {
            id: ringCanvas
            anchors.fill: parent
            antialiasing: true

            property real val: Math.max(0, Math.min(100, gauge.value)) / 100
            Behavior on val {
                NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
            }
            property color track: gauge.theme
                ? Qt.rgba(gauge.theme.colFg.r, gauge.theme.colFg.g,
                    gauge.theme.colFg.b, 0.14)
                : "#2a3440"
            property color ink: gauge.ringTint.a > 0
                ? gauge.ringTint
                : (gauge.theme ? gauge.theme.accent : "#4f8ff7")

            onValChanged: requestPaint()
            onTrackChanged: requestPaint()
            onInkChanged: requestPaint()

            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                var cx = width / 2
                var cy = height / 2
                var r = Math.min(width, height) / 2 - 3.5
                ctx.lineWidth = 4.5
                ctx.lineCap = "round"

                ctx.beginPath()
                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                ctx.strokeStyle = track
                ctx.stroke()

                if (val > 0.002) {
                    ctx.beginPath()
                    ctx.arc(cx, cy, r, -Math.PI / 2,
                        -Math.PI / 2 + Math.PI * 2 * val)
                    ctx.strokeStyle = ink
                    ctx.stroke()
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: gauge.text
            color: gauge.theme ? gauge.theme.colFg : "#ffffff"
            font.family: gauge.theme ? gauge.theme.fontFamily : ""
            font.pixelSize: 11
            font.bold: true
        }
    }

    readonly property string clockText: {
        var h = now.getHours()
        var m = now.getMinutes()
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
    }

    // Nền panel navy-đen đã do Shape của pill trong Bar.qml vẽ (cùng màu
    // expPanelBg, cùng bo góc động theo pill). Không vẽ thêm hình chữ nhật
    // nền ở đây vì lúc morph nó sẽ lộ góc vuông / lệch bo góc với Shape.
    Rectangle {
        x: 0
        y: 0
        width: ccView.width
        height: ccView.implicitHeight
        topLeftRadius: cc.topCornerRadius
        topRightRadius: cc.topCornerRadius
        bottomLeftRadius: ccView.theme.barBottomRadius
        bottomRightRadius: ccView.theme.barBottomRadius
        color: ccView.panelBg
        visible: false
    }

    Timer {
        interval: 30000
        repeat: true
        running: cc.isOpen
        onTriggered: ccView.now = new Date()
    }

    Connections {
        target: cc
        function onIsOpenChanged() {
            if (cc.isOpen) {
                ccView.now = new Date()
            } else {
                ccView.hoveredKey = ""
                ccView.detailKey = ""
            }
        }
    }

    // Đường bao blob "expressive" giống bộ shape trong video (Material shapes):
    // circle / squircle / diamond / cookie (9 múi) / bloom (8 cánh) / star (12 gai).
    function blobPath(w, h, kind) {
        var n = 2.0
        var lobes = 0
        var amp = 0.0
        if (kind === "squircle") {
            n = 3.6
        } else if (kind === "diamond") {
            n = 1.7
        } else if (kind === "cookie") {
            lobes = 8
            amp = 0.085
        } else if (kind === "bloom") {
            lobes = 6
            amp = 0.12
        } else if (kind === "star") {
            lobes = 8
            amp = 0.17
        }
        var pts = []
        var count = lobes > 0 ? lobes * 4 : 24
        var cx = w / 2
        var cy = h / 2
        var rx = w / 2 - 0.5
        var ry = h / 2 - 0.5
        if (lobes > 0) {
            rx /= (1 + amp)
            ry /= (1 + amp)
        }
        for (var i = 0; i < count; i++) {
            var a = i / count * Math.PI * 2 - Math.PI / 2
            var x
            var y
            if (lobes > 0) {
                var r = 1 + amp * Math.cos(lobes * a)
                x = cx + Math.cos(a) * rx * r
                y = cy + Math.sin(a) * ry * r
            } else {
                var e = 2 / n
                var c = Math.cos(a)
                var s = Math.sin(a)
                x = cx + (c >= 0 ? 1 : -1) * Math.pow(Math.abs(c), e) * rx
                y = cy + (s >= 0 ? 1 : -1) * Math.pow(Math.abs(s), e) * ry
            }
            pts.push([x, y])
        }
        var d = ""
        var m = pts.length
        for (var j = 0; j < m; j++) {
            var p0 = pts[(j - 1 + m) % m]
            var p1 = pts[j]
            var p2 = pts[(j + 1) % m]
            var p3 = pts[(j + 2) % m]
            var c1x = p1[0] + (p2[0] - p0[0]) / 6
            var c1y = p1[1] + (p2[1] - p0[1]) / 6
            var c2x = p2[0] - (p3[0] - p1[0]) / 6
            var c2y = p2[1] - (p3[1] - p1[1]) / 6
            if (j === 0)
                d += "M " + p1[0].toFixed(2) + " " + p1[1].toFixed(2) + " "
            d += "C " + c1x.toFixed(2) + " " + c1y.toFixed(2) + " "
                + c2x.toFixed(2) + " " + c2y.toFixed(2) + " "
                + p2[0].toFixed(2) + " " + p2[1].toFixed(2) + " "
        }
        return d + "Z"
    }

    // 24 tile lưới 8×3 — đúng thứ tự icon/dáng blob của video.
    readonly property var tiles: [
        { "key": "battery", "icon": "󰁹", "shape": "squircle" },
        { "key": "wifi", "icon": cc.wifiOn ? "󰤨" : "󰖪", "shape": "cookie" },
        { "key": "media", "icon": "󰝚", "shape": "squircle" },
        { "key": "network", "icon": "󰒊", "shape": "bloom" },
        { "key": "bluetooth", "icon": cc.btOn ? "󰂯" : "󰂲", "shape": "diamond" },
        { "key": "notifications", "icon": cc.notifManager.dndOn ? "󰂛" : "󰂚", "shape": "star" },
        { "key": "sound", "icon": cc.volMuted ? "󰖁" : "󰕾", "shape": "squircle" },
        { "key": "calendar", "icon": "󰃭", "shape": "cookie" },

        { "key": "apps", "icon": "󰀻", "shape": "cookie" },
        { "key": "settings", "icon": "󰒓", "shape": "star" },
        { "key": "capture", "icon": "󰕧", "shape": "squircle" },
        { "key": "wallpaper", "icon": "󰋩", "shape": "cookie" },
        { "key": "performance", "icon": "󱎴", "shape": "diamond" },
        { "key": "devices", "icon": "󰐎", "shape": "cookie" },
        { "key": "clipboard", "icon": "󰅍", "shape": "squircle" },
        { "key": "processes", "icon": "󱕍", "shape": "star" },

        { "key": "displays", "icon": "󰌢", "shape": "cookie" },
        { "key": "game", "icon": "󰊴", "shape": "diamond" },
        { "key": "camera", "icon": "󰄀", "shape": "squircle" },
        { "key": "cast", "icon": "󰕬", "shape": "cookie" },
        { "key": "debug", "icon": "󰃤", "shape": "star" },
        { "key": "power", "icon": "󰐥", "shape": "bloom" },
        { "key": "theme", "icon": "󰏘", "shape": "cookie" },
        { "key": "preferences", "icon": "󰒓", "shape": "cookie" }
    ]

    function tileTitle(key) {
        var t = ccView.theme
        switch (key) {
        case "battery": return "Battery"
        case "wifi": return t.tr("wifi")
        case "media": return t.tr("mediaPlay")
        case "network": return t.tr("network")
        case "bluetooth": return t.tr("bluetooth")
        case "notifications": return "Notifications"
        case "sound": return "Sound"
        case "calendar": return "Calendar"
        case "apps": return t.tr("apps")
        case "settings":
        case "preferences": return t.tr("settings")
        case "capture": return "Capture"
        case "wallpaper": return t.tr("tabWallpaper")
        case "performance": return "Performance"
        case "devices": return "Devices"
        case "clipboard": return "Clipboard"
        case "processes": return "Processes"
        case "displays": return "Displays"
        case "game": return "Game Mode"
        case "camera": return t.tr("screenshot")
        case "cast": return "Display"
        case "debug": return "Debug"
        case "power": return "Power"
        case "theme": return "Design Studio"
        default: return ""
        }
    }

    function toggleQuick(key) {
        if (key === "wifi") {
            cc.wifiOn = !cc.wifiOn
            cc.execCmd(["nmcli", "radio", "wifi", cc.wifiOn ? "on" : "off"])
        } else if (key === "bluetooth") {
            cc.btOn = !cc.btOn
            cc.execCmd(["bluetoothctl", "power", cc.btOn ? "on" : "off"])
        } else if (key === "dnd") {
            cc.notifManager.dndOn = !cc.notifManager.dndOn
        } else if (key === "night") {
            cc.setNightLight(!cc.nightOn)
        } else if (key === "caffeine") {
            cc.caffeineOn = !cc.caffeineOn
        } else if (key === "obs") {
            var enable = !cc.obsRunning
            cc.obsRunning = enable
            if (enable)
                cc.execCmd(["sh", "-c", "pgrep -x obs >/dev/null || setsid -f obs >/dev/null 2>&1"])
        } else if (key === "sound") {
            cc.volMuted = !cc.volMuted
            cc.execCmd(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
        } else if (key === "game") {
            cc.powerProfile = gameModeOn ? "balanced" : "performance"
            cc.execCmd(["powerprofilesctl", "set", cc.powerProfile])
        } else if (key === "visualizer") {
            cc.visualizerOn = !cc.visualizerOn
        }
    }

    // ── Trang chi tiết: dữ liệu Wi-Fi / Bluetooth ─────────────────────
    function detailTitle(key) {
        switch (key) {
        case "wifi": return ccView.theme.tr("wifi")
        case "bluetooth": return ccView.theme.tr("bluetooth")
        case "sound": return "Sound"
        case "night": return "Night light"
        case "game": return "Game Mode"
        case "dnd": return ccView.theme.tr("dndLong")
        case "notifications": return "Notifications"
        case "battery": return "Battery"
        case "power": return "Power"
        case "visualizer": return "Visualizer"
        }
        return ""
    }

    // nmcli -t escape dấu ':' bằng '\:' nên phải tự tách.
    function splitNmcli(line) {
        var out = []
        var cur = ""
        for (var i = 0; i < line.length; i++) {
            var ch = line.charAt(i)
            if (ch === "\\" && i + 1 < line.length) {
                cur += line.charAt(i + 1)
                i++
            } else if (ch === ":") {
                out.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        out.push(cur)
        return out
    }

    function refreshWifi() {
        if (wifiProc.running)
            wifiProc.running = false
        wifiProc.running = true
    }

    function parseWifi(text) {
        var nets = []
        var lines = String(text || "").split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line === "")
                continue
            var p = splitNmcli(line)
            if (p.length < 4)
                continue
            var ssid = p[1]
            if (ssid === "")
                continue
            var dup = false
            for (var j = 0; j < nets.length; j++) {
                if (nets[j].ssid === ssid) {
                    nets[j].signal = Math.max(nets[j].signal, parseInt(p[2]) || 0)
                    if (p[0].indexOf("*") !== -1)
                        nets[j].inUse = true
                    dup = true
                    break
                }
            }
            if (dup)
                continue
            nets.push({
                "ssid": ssid,
                "signal": parseInt(p[2]) || 0,
                "security": p[3] || "",
                "inUse": p[0].indexOf("*") !== -1
            })
        }
        nets.sort(function (a, b) {
            if (a.inUse !== b.inUse)
                return a.inUse ? -1 : 1
            return b.signal - a.signal
        })
        wifiNets = nets
    }

    function parseBtAll(text) {
        var raw = String(text || "")
        var idx = raw.indexOf("---CONNECTED---")
        var all = idx >= 0 ? raw.substring(0, idx) : raw
        btConnectedMacs = idx >= 0 ? raw.substring(idx + 15) : ""
        var list = []
        var lines = all.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line.indexOf("Device ") !== 0)
                continue
            var rest = line.substring(7)
            var sp = rest.indexOf(" ")
            var mac = sp > 0 ? rest.substring(0, sp) : rest
            var name = sp > 0 ? rest.substring(sp + 1) : mac
            list.push({
                "name": name,
                "mac": mac,
                "connected": btConnectedMacs.indexOf(mac) !== -1
            })
        }
        btDevices = list
    }

    function connectWifi(ssid) {
        if (wifiConnectProc.running || ssid === "")
            return
        wifiBusy = ssid
        wifiConnectProc.target = ssid
        wifiConnectProc.running = true
    }

    function refreshWifiList() {
        if (!wifiRescan.running)
            wifiRescan.running = true
    }

    function toggleBtDevice(mac, connected) {
        if (btActionProc.running || mac === "")
            return
        btActionProc.command = ["bluetoothctl", connected ? "disconnect" : "connect", mac]
        btActionProc.running = true
    }

    function refreshBt() {
        if (btProc.running)
            btProc.running = false
        btProc.running = true
    }

    function setProfile(p) {
        cc.powerProfile = p
        cc.execCmd(["powerprofilesctl", "set", p])
    }

    function setNightTemp(kelvin) {
        nightTemp = Math.max(2500, Math.min(6500, Math.round(kelvin)))
        if (cc.nightOn) {
            cc.execCmd(["sh", "-c",
                "pkill -x hyprsunset 2>/dev/null; sleep 0.15; setsid -f hyprsunset -t " + nightTemp + " >/dev/null 2>&1"])
        }
    }

    function detailIcon(key) {
        switch (key) {
        case "wifi": return "󰤨"
        case "bluetooth": return "󰂯"
        case "sound": return "󰕾"
        case "night": return "󰃛"
        case "game": return "󰊴"
        case "visualizer": return "󰝚"
        case "dnd": return "󰂛"
        case "notifications": return "󰂚"
        case "battery": return "󰁹"
        case "power": return "󰐥"
        }
        return "󰍜"
    }

    function detailOn(key) {
        switch (key) {
        case "wifi": return cc.wifiOn
        case "bluetooth": return cc.btOn
        case "sound": return !cc.volMuted
        case "night": return cc.nightOn
        case "game": return ccView.gameModeOn
        case "visualizer": return cc.visualizerOn
        case "dnd": return cc.notifManager.dndOn
        case "notifications": return cc.notifManager.dndOn
        }
        return false
    }

    function toggleDetail(key) {
        if (key === "notifications")
            toggleQuick("dnd")
        else
            toggleQuick(key)
    }

    function batteryLabel() {
        var st = ccView.batStatus !== "" ? ccView.batStatus : cc.batteryState
        if (st === "Charging") return "Charging · plugged in"
        if (st === "Full" || st === "Fully charged") return "Fully charged · plugged in"
        if (st === "Not charging") return "Plugged in · not charging"
        if (st === "Discharging") return "On battery"
        return st !== "" ? st : "Battery status"
    }

    function batteryGlyph() {
        var p = ccView.batteryPercent
        var st = ccView.batStatus !== "" ? ccView.batStatus : cc.batteryState
        if (st === "Charging") return "󰂄"
        if (p < 0) return "󰁹"
        if (p >= 95) return "󰁹"
        if (p >= 80) return "󰂂"
        if (p >= 60) return "󰂁"
        if (p >= 40) return "󰂀"
        if (p >= 20) return "󰁾"
        if (p >= 10) return "󰁻"
        return "󰁺"
    }

    function gpuName() {
        return ccView.gpuPct >= 0 ? "Intel iGPU" : "unavailable"
    }

    function signalIcon(sig) {
        if (sig >= 80) return "󰤨"
        if (sig >= 60) return "󰤥"
        if (sig >= 40) return "󰤢"
        if (sig >= 20) return "󰤟"
        return "󰤯"
    }

    Process {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: ccView.parseWifi(text)
        }
    }

    Process {
        id: wifiRescan
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: wifiRescanTimer.restart()
    }

    Timer {
        id: wifiRescanTimer
        interval: 1300
        onTriggered: ccView.refreshWifi()
    }

    Process {
        id: btProc
        command: ["sh", "-c",
            "bluetoothctl devices; echo '---CONNECTED---'; bluetoothctl devices Connected"]
        stdout: StdioCollector {
            onStreamFinished: ccView.parseBtAll(text)
        }
    }

    Connections {
        target: ccView
        function onDetailKeyChanged() {
            if (ccView.detailKey === "wifi" && cc.isOpen)
                ccView.refreshWifi()
            else if (wifiProc.running)
                wifiProc.running = false
            if (ccView.detailKey === "bluetooth" && cc.isOpen)
                ccView.refreshBt()
            else if (btProc.running)
                btProc.running = false
            if (ccView.detailKey === "battery" && cc.isOpen
                    && !batteryProc.running)
                batteryProc.running = true
        }
    }

    Process {
        id: wifiConnectProc
        property string target: ""
        command: ["nmcli", "-w", "20", "dev", "wifi", "connect", target]
        onExited: {
            ccView.wifiBusy = ""
            ccView.refreshWifiList()
        }
    }

    Process {
        id: btActionProc
        onExited: btRefreshTimer.restart()
    }

    Timer {
        id: btRefreshTimer
        interval: 700
        onTriggered: ccView.refreshBt()
    }

    Timer {
        id: wifiAutoRefresh
        interval: 12000
        repeat: true
        running: cc.isOpen && ccView.detailKey === "wifi" && cc.wifiOn
        onTriggered: ccView.refreshWifi()
    }

    // ── Menu pin: đọc CPU / RAM / GPU / pin định kỳ khi trang Battery mở ──
    Process {
        id: batteryProc
        command: ["python3",
            Quickshell.env("HOME") + "/.config/quickshell/scripts/cc-battery-stats.py"]
        stdout: StdioCollector {
            onStreamFinished: ccView.applyBatteryStats(text)
        }
    }

    Timer {
        id: batteryTimer
        interval: 3000
        repeat: true
        running: cc.isOpen && ccView.detailKey === "battery"
        onTriggered: {
            if (!batteryProc.running)
                batteryProc.running = true
        }
    }

    function applyBatteryStats(text) {
        var parts = String(text || "").trim().split(";")
        var d = {}
        for (var i = 0; i < parts.length; i++) {
            var kv = parts[i].split("=")
            if (kv.length >= 2)
                d[kv[0]] = kv.slice(1).join("=")
        }
        var n
        if (d.cpu !== undefined) {
            n = parseInt(d.cpu)
            if (!isNaN(n)) cpuPct = Math.max(0, Math.min(100, n))
        }
        if (d.ram !== undefined) {
            n = parseInt(d.ram)
            if (!isNaN(n)) ramPct = Math.max(0, Math.min(100, n))
        }
        if (d.gpu !== undefined) {
            n = parseInt(d.gpu)
            if (!isNaN(n)) gpuPct = n
        }
        if (d.memused !== undefined) {
            n = parseFloat(d.memused)
            if (!isNaN(n)) memUsedGb = n
        }
        if (d.memtotal !== undefined) {
            n = parseFloat(d.memtotal)
            if (!isNaN(n)) memTotalGb = n
        }
        if (d.cores !== undefined) {
            n = parseInt(d.cores)
            if (!isNaN(n)) cpuCores = n
        }
        if (d.bat !== undefined) {
            n = parseInt(d.bat)
            if (!isNaN(n)) batPct = n
        }
        if (d.status !== undefined)
            batStatus = d.status
        if (d.health !== undefined) {
            n = parseInt(d.health)
            if (!isNaN(n)) batHealth = n
        }
        if (d.cycles !== undefined) {
            n = parseInt(d.cycles)
            if (!isNaN(n)) batCycles = n
        }
        if (d.watts !== undefined) {
            n = parseFloat(d.watts)
            if (!isNaN(n)) batWatts = n
        }
    }

    function runGridAction(key) {
        // Các nút ở lưới dưới mở thẳng trang chi tiết tương ứng trong CC.
        if (key === "wifi" || key === "bluetooth" || key === "notifications"
                || key === "battery" || key === "sound" || key === "visualizer"
                || key === "night" || key === "power") {
            ccView.detailKey = key
            return
        }
        if (key === "game" || key === "performance") {
            ccView.detailKey = "game"
            return
        }
        if (key === "network") {
            ccView.detailKey = "wifi"
            return
        }
        if (key === "devices") {
            ccView.detailKey = "bluetooth"
            return
        }
        if (key === "processes") {
            ccView.detailKey = "battery"
            return
        }
        if (key === "theme") {
            cc.openThemeMenu()
            return
        }
        if (key === "settings" || key === "preferences") {
            cc.openSettingsMenu()
            return
        }
        if (key === "wallpaper") {
            cc.openWallpaperMenu()
            return
        }
        if (key === "apps") {
            cc.close()
            if (cc.launcher)
                cc.launcher.show()
            return
        }
        if (key === "media") {
            if (cc.activePlayer && cc.activePlayer.canTogglePlaying)
                cc.activePlayer.togglePlaying()
            return
        }
        if (key === "screenshot" || key === "capture" || key === "camera") {
            cc.close()
            cc.execCmd(["sh", "-c", "mkdir -p \"$HOME/Pictures/Screenshots\"; grim -g \"$(slurp)\" \"$HOME/Pictures/Screenshots/Screenshot_$(date +%Y%m%d_%H%M%S).png\""])
            return
        }
        if (key === "home") {
            cc.close()
            cc.execCmd(["xdg-open", Quickshell.env("HOME")])
            return
        }
        if (key === "terminal") {
            cc.close()
            cc.execCmd(["sh", "-c", "if [ -n \"$TERMINAL\" ] && command -v \"$TERMINAL\" >/dev/null 2>&1; then exec \"$TERMINAL\"; fi; for t in xdg-terminal-exec kitty alacritty foot wezterm ghostty konsole gnome-terminal xterm; do command -v \"$t\" >/dev/null 2>&1 && exec \"$t\"; done"])
            return
        }
        if (key === "weather") {
            cc.refreshWeather()
            return
        }
        if (key === "brightness" || key === "cast") {
            var next = cc.brightPct < 30 ? 50 : (cc.brightPct < 60 ? 75 : (cc.brightPct < 90 ? 100 : 25))
            cc.brightPct = next
            cc.execCmd(["brightnessctl", "s", next + "%"])
            return
        }
        if (key === "clearNotifs") {
            cc.notifManager.clearAll()
            return
        }
        if (key === "mute") {
            cc.volMuted = !cc.volMuted
            cc.execCmd(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
            return
        }
        if (key === "dnd" || key === "night" || key === "caffeine" || key === "obs") {
            toggleQuick(key)
            return
        }
        if (key === "lock" || key === "suspend" || key === "logout"
                || key === "reboot" || key === "shutdown")
            cc.triggerPower(key)
    }

    Column {
        id: expBody
        opacity: ccView.detailKey === "" ? 1 : 0
        visible: opacity > 0.01
        enabled: ccView.detailKey === ""
        layer.enabled: opacity > 0.01 && opacity < 0.99
        x: 12
        width: ccView.width - 24
        y: 0
        spacing: 5

        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        transform: Translate {
            x: ccView.detailKey === "" ? 0 : -12
            Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        }

        // ── Header: giờ lớn + thứ/ngày · thời tiết · quà · companion · đóng ──
        Item {
            width: parent.width
            height: 52

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ccView.clockText
                    color: ccView.theme.colFg
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 28
                    font.bold: true
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        text: ccView.theme.weekdayLong[ccView.now.getDay()]
                        color: ccView.theme.colFg
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Text {
                        text: ccView.now.getDate() + " "
                            + ccView.theme.monthNames[ccView.now.getMonth()] + " "
                            + ccView.now.getFullYear()
                        color: ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 8
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7

                // 1) Pill thời tiết (tím, blob mây + nhiệt độ) — đúng vị trí video.
                Rectangle {
                    width: 42
                    height: 24
                    radius: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: ccView.weatherPillBg

                    Row {
                        anchors.centerIn: parent
                        spacing: 2

                        Item {
                            id: wxBlob
                            width: 16
                            height: 16
                            anchors.verticalCenter: parent.verticalCenter

                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeWidth: -1
                                    fillColor: ccView.weatherBlob
                                    PathSvg { path: ccView.blobPath(wxBlob.width, wxBlob.height, "cookie") }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰖕"
                                color: ccView.theme.onColor(ccView.weatherBlob)
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 8
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: ("" + cc.weatherTemp).replace("°C", "°")
                            color: ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 8
                            font.bold: true
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.refreshWeather()
                    }
                }

                // 2) Blob quà tặng trong header video.
                Item {
                    id: giftBlob
                    width: 23
                    height: 23
                    anchors.verticalCenter: parent.verticalCenter

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: -1
                            fillColor: giftArea.containsMouse ? ccView.theme.colHover : ccView.giftBlobBg
                            PathSvg { path: ccView.blobPath(giftBlob.width, giftBlob.height, "cookie") }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰏗"
                        color: ccView.theme.colFg
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: giftArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.refreshWeather()
                    }
                }

                // 3) Pill companion: mèo + Off (companion trong video đang tắt).
                Rectangle {
                    width: 51
                    height: 24
                    radius: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: ccView.catPillBg

                    Row {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰄛"
                            color: "#d68b58"
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 12
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Off"
                            color: ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 8
                            font.bold: true
                        }
                    }
                }

                Rectangle {
                    width: 14
                    height: 24
                    radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: closeArea.containsMouse
                        ? ccView.theme.colHover
                        : "transparent"

                    Behavior on color { ColorAnimation { duration: 130 } }

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: closeArea.containsMouse
                            ? ccView.theme.colFg
                            : ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 9
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.close()
                    }
                }
            }
        }

        // ── 6 pill bật/tắt (2 × 3) ─────────────────────────────────────
        Grid {
            id: togglesGrid
            width: parent.width
            columns: 3
            columnSpacing: 9
            rowSpacing: 5

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: ccView.theme.tr("wifi")
                subLabel: cc.wifiOn && cc.wifiSsid !== ""
                    ? cc.wifiSsid
                    : (cc.wifiOn ? "On" : "Off")
                icon: cc.wifiOn ? "󰤨" : "󰖪"
                active: cc.wifiOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "wifi"
                onExpanded: ccView.detailKey = "wifi"
            }

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: ccView.theme.tr("bluetooth")
                subLabel: cc.btOn ? "On" : "Off"
                icon: cc.btOn ? "󰂯" : "󰂲"
                active: cc.btOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "bluetooth"
                onExpanded: ccView.detailKey = "bluetooth"
            }

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: ccView.theme.tr("dndLong")
                icon: cc.notifManager.dndOn ? "󰂛" : "󰂚"
                active: cc.notifManager.dndOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "notifications"
                onExpanded: ccView.detailKey = "notifications"
            }

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: "Sound"
                subLabel: cc.volMuted ? ccView.theme.tr("mute") : (cc.volPct + " %")
                icon: cc.volMuted ? "󰖁" : "󰕾"
                active: !cc.volMuted
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "sound"
                onExpanded: ccView.detailKey = "sound"
            }

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: "Night light"
                subLabel: cc.nightOn ? "On" : "Off"
                icon: "󰃛"
                active: cc.nightOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "night"
                onExpanded: ccView.detailKey = "night"
            }

            QuickToggle {
                width: (togglesGrid.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: "Game Mode"
                subLabel: ccView.gameModeOn ? "Performance" : "Off"
                icon: "󰊴"
                active: ccView.gameModeOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "game"
                onExpanded: ccView.detailKey = "game"
            }
        }

        // ── Hàng 3: visualizer + media pill tím (span hai cột) ─────────
        Row {
            width: parent.width
            height: 44
            spacing: 9

            QuickToggle {
                id: visualizerPill
                width: (parent.width - 18) / 3
                height: 44
                theme: ccView.theme
                label: "Visualizer"
                labelFontSize: 8
                subLabel: cc.visualizerOn ? "On" : "Off"
                icon: "󰝚"
                active: cc.visualizerOn
                accentColor: ccView.theme.accent
                onToggled: ccView.detailKey = "visualizer"
                onExpanded: ccView.detailKey = "visualizer"
            }

            // Thẻ media (span 2 cột) — nền tím giống video + waveform + điều khiển
            Rectangle {
                id: mediaCard
                width: parent.width - visualizerPill.width - 9
                height: 44
                radius: 22
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: ccView.mediaA
                    }
                    GradientStop {
                        position: 0.45
                        color: ccView.mediaA
                    }
                    GradientStop {
                        position: 1.0
                        color: ccView.mediaB
                    }
                }

                Rectangle {
                    id: artChip
                    x: 6
                    width: 30
                    height: 30
                    radius: 15
                    anchors.verticalCenter: parent.verticalCenter
                    color: ccView.mediaArt
                    clip: true

                    Image {
                        id: artImage
                        anchors.fill: parent
                        source: cc.activePlayer ? (cc.activePlayer.trackArtUrl || "") : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !artImage.visible
                        text: "󰝚"
                        color: ccView.theme.onColor(ccView.mediaArt)
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 13
                    }
                }

                Row {
                    id: mediaControls
                    anchors.right: parent.right
                    anchors.rightMargin: 7
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    // Dải sóng chấm nhỏ như video (luôn hiển thị, chạy khi đang phát).
                    Waveform {
                        id: mediaWave
                        anchors.verticalCenter: parent.verticalCenter
                        width: 54
                        height: 11
                        bars: 14
                        color: ccView.theme.colFg
                        opacity: 0.58
                        playing: cc.isOpen
                            && !!(cc.activePlayer && cc.activePlayer.isPlaying)
                    }

                    Item {
                        width: 18
                        height: 26
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            anchors.fill: parent
                            radius: 13
                            color: playArea.containsMouse ? ccView.mediaInkFaint : "transparent"
                        }

                        Text {
                            anchors.centerIn: parent
                            text: (cc.activePlayer && cc.activePlayer.isPlaying) ? "󰏤" : "󰐊"
                            color: ccView.theme.colFg
                            opacity: 0.88
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: playArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (cc.activePlayer && cc.activePlayer.canTogglePlaying)
                                    cc.activePlayer.togglePlaying()
                            }
                        }
                    }
                }

                Column {
                    anchors.left: artChip.right
                    anchors.leftMargin: 7
                    anchors.right: mediaControls.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: cc.activePlayer && cc.activePlayer.trackTitle
                            ? cc.activePlayer.trackTitle
                            : ccView.theme.tr("noMedia")
                        color: ccView.theme.colFg
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: cc.activePlayer && cc.activePlayer.trackArtist
                            ? cc.activePlayer.trackArtist
                            : ccView.theme.tr("nothingPlaying")
                        color: ccView.theme.colFg
                        opacity: 0.72
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 7
                    }
                }
            }
        }

        // ── Lưới 8×3 tile blob "expressive" (giống khu icon trong video) ──
        Item {
            width: parent.width
            height: gridBox.height + 4

            Rectangle {
                id: gridBox
                y: 4
                width: parent.width
                height: 176
                radius: 16
                color: ccView.gridWell

                Grid {
                    id: tileGrid
                    x: (gridBox.width - (8 * 40 + 7 * 5.5)) / 2
                    y: 9
                    columns: 8
                    columnSpacing: 5.5
                    rowSpacing: 9

                    Repeater {
                        model: ccView.tiles

                        delegate: Item {
                            id: tile
                            required property var modelData

                            readonly property bool hot: tileArea.containsMouse
                            readonly property bool lit: !!modelData.lit && !hot
                            readonly property color fill: hot
                                ? ccView.tileHot
                                : lit
                                    ? ccView.tileLit
                                    : ccView.tileRest

                            width: 40
                            height: 39
                            transformOrigin: Item.Center
                            // Hover phồng nhẹ, bấm lún xuống rồi nảy lại.
                            scale: tileArea.pressed ? 0.86 : (hot ? 1.07 : 1)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: 160
                                    easing.type: Easing.OutBack
                                    easing.overshoot: 1.4
                                }
                            }

                            Shape {
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeWidth: -1
                                    fillColor: tile.fill

                                    Behavior on fillColor { ColorAnimation { duration: 110 } }

                                    PathSvg {
                                        path: ccView.blobPath(tile.width, tile.height,
                                            tile.modelData.shape || "circle")
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: tile.modelData.icon
                                color: ccView.tileInk
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 16
                            }

                            MouseArea {
                                id: tileArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: ccView.hoveredKey = tile.modelData.key
                                onExited: {
                                    if (ccView.hoveredKey === tile.modelData.key)
                                        ccView.hoveredKey = ""
                                }
                                onClicked: ccView.runGridAction(tile.modelData.key)
                            }
                        }
                    }
                }

                // Nhãn nổi tên tile đang rê chuột (giống tooltip của các CC khác).
                Rectangle {
                    id: tileHint

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 148
                    width: hintText.implicitWidth + 16
                    height: 19
                    radius: 9.5
                    color: ccView.theme.mixColor(ccView.theme.colRaised,
                        ccView.theme.accent, 0.24)
                    border.width: 1
                    border.color: ccView.theme.mixColor(ccView.theme.colBorder,
                        ccView.theme.accent, 0.28)
                    opacity: ccView.hoveredKey !== "" ? 1 : 0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                    }

                    Text {
                        id: hintText
                        anchors.centerIn: parent
                        text: ccView.hoveredKey !== ""
                            ? ccView.tileTitle(ccView.hoveredKey) : ""
                        color: ccView.theme.colFg
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 8
                        font.bold: true
                    }
                }

            }
        }
    }

    // ── Trang chi tiết (Wi-Fi / Bluetooth / Sound / Night light / Game / Visualizer) ──
    Column {
        id: detailBody
        opacity: ccView.detailKey !== "" ? 1 : 0
        visible: opacity > 0.01
        enabled: ccView.detailKey !== ""
        layer.enabled: opacity > 0.01 && opacity < 0.99
        x: 12
        width: ccView.width - 24
        y: 0
        spacing: 8

        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        transform: Translate {
            x: ccView.detailKey !== "" ? 0 : 12
            Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        }

        // Header: quay lại + tiêu đề + công tắc chính
        Item {
            width: parent.width
            height: 46

            Rectangle {
                id: backBtn
                width: 30
                height: 30
                radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: backArea.containsMouse ? ccView.theme.colHover : ccView.theme.colSoft

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: ccView.theme.colFg
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 20
                }

                MouseArea {
                    id: backArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ccView.detailKey = ""
                }
            }

            Item {
                anchors.left: backBtn.right
                anchors.leftMargin: 10
                anchors.right: detailSwitch.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                height: 20

                Text {
                    id: detailIconText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: ccView.detailIcon(ccView.lastDetailKey)
                    color: ccView.theme.accent
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 16
                }

                Text {
                    anchors.left: detailIconText.right
                    anchors.leftMargin: 7
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: ccView.detailTitle(ccView.lastDetailKey)
                    color: ccView.theme.colFg
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 15
                    font.bold: true
                }
            }

            PillSwitch {
                id: detailSwitch
                anchors.right: detailClose.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                theme: ccView.theme
                visible: ccView.lastDetailKey !== "battery"
                    && ccView.lastDetailKey !== "power"
                checked: ccView.detailOn(ccView.lastDetailKey)
                onToggled: ccView.toggleDetail(ccView.lastDetailKey)
            }

            Rectangle {
                id: detailClose
                width: 26
                height: 26
                radius: 13
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                color: detailCloseArea.containsMouse
                    ? ccView.theme.colHover
                    : ccView.theme.colSoft

                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: detailCloseArea.containsMouse
                        ? ccView.theme.colFg
                        : ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 9
                }

                MouseArea {
                    id: detailCloseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: cc.close()
                }
            }
        }

        // ── Battery / Power (layout giống video: hero xanh + wavy bar, 2 card, status) ──
        Column {
            visible: ccView.lastDetailKey === "battery"
            width: parent.width
            spacing: 8

            // Hero pin: nền gradient xanh lục (đỏ khi pin yếu ≤ 20%), blob và sóng sine
            Rectangle {
                id: batHero
                readonly property bool low: ccView.batteryPercent >= 0
                    && ccView.batteryPercent <= 20
                readonly property color bright: low ? "#ff7b7b" : "#3df08a"
                readonly property color secondary: low ? "#ffd9d9" : "#d7f8e4"
                readonly property color topColor: ccView.theme.expressiveDark
                    ? (low ? "#6b1a1f" : "#0f6a36")
                    : ccView.theme.mixColor(ccView.gridWell,
                        low ? "#c62828" : "#16803c", 0.72)
                readonly property color bottomColor: ccView.theme.expressiveDark
                    ? (low ? "#451014" : "#0a4a26")
                    : ccView.theme.mixColor(ccView.gridWell,
                        low ? "#8e1c1c" : "#0d5c2e", 0.78)

                width: parent.width
                height: 122
                radius: 20
                gradient: Gradient {
                    GradientStop { position: 0.0; color: batHero.topColor }
                    GradientStop { position: 1.0; color: batHero.bottomColor }
                }
                border.width: 1
                border.color: ccView.theme.mixColor(batHero.bottomColor,
                    batHero.bright, 0.35)

                Column {
                    anchors.left: parent.left
                    anchors.right: batCookie.left
                    anchors.top: parent.top
                    anchors.leftMargin: 16
                    anchors.rightMargin: 12
                    anchors.topMargin: 12
                    spacing: 2

                    Row {
                        spacing: 2
                        Text {
                            text: ccView.batteryPercent >= 0 ? String(ccView.batteryPercent) : "--"
                            color: batHero.bright
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 38
                            font.bold: true
                        }
                        Text {
                            anchors.baseline: parent.children[0].baseline
                            text: "%"
                            color: batHero.bright
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 18
                            font.bold: true
                        }
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: ccView.batteryLabel()
                        color: batHero.secondary
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Item {
                    id: batCookie
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    width: 62
                    height: 62

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeWidth: -1
                            fillColor: batHero.bright
                            PathSvg { path: ccView.blobPath(62, 62, "cookie") }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: ccView.batteryGlyph()
                        color: batHero.low ? "#4a0a0d" : "#052e16"
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 22
                    }
                }

                // Thanh sóng sine giống video
                Canvas {
                    id: wavyBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.bottomMargin: 14
                    height: 14

                    property real pct: Math.max(0, Math.min(100, ccView.batteryPercent)) / 100
                    property color waveColor: batHero.bright
                    onPctChanged: requestPaint()
                    onWaveColorChanged: requestPaint()
                    Component.onCompleted: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var w = width
                        var cy = height / 2
                        var splitX = w * pct

                        // Phần chưa đầy: đường thẳng mảnh tối
                        if (splitX < w) {
                            ctx.beginPath()
                            ctx.moveTo(splitX, cy)
                            ctx.lineTo(w, cy)
                            ctx.strokeStyle = "rgba(255, 255, 255, 0.22)"
                            ctx.lineWidth = 3
                            ctx.lineCap = "round"
                            ctx.stroke()
                        }

                        // Phần đã đầy: sóng sine xanh sáng
                        if (splitX > 2) {
                            ctx.beginPath()
                            var amp = 3.5
                            var period = 18
                            for (var x = 0; x <= splitX; x += 2) {
                                var y = cy + Math.sin((x / period) * Math.PI * 2) * amp
                                if (x === 0) ctx.moveTo(x, y)
                                else ctx.lineTo(x, y)
                            }
                            ctx.strokeStyle = waveColor
                            ctx.lineWidth = 3.5
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            ctx.stroke()
                        }
                    }
                }
            }

            // Hàng giữa: 2 card ngang giống video (Health + vòng tròn | Power & Cycles)
            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 68
                    radius: 18
                    color: ccView.gridWell

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Text {
                            text: "♡ Health"
                            color: ccView.theme.colMuted
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 10
                        }

                        Text {
                            text: ccView.batHealth >= 0 ? (ccView.batHealth + " %") : "–"
                            color: ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }

                    RingGauge {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        height: 40
                        theme: ccView.theme
                        value: ccView.batHealth >= 0 ? ccView.batHealth : 0
                        text: ""
                        ringTint: batHero.bright
                    }
                }

                Rectangle {
                    width: (parent.width - 8) / 2
                    height: 68
                    radius: 18
                    color: ccView.gridWell

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Text {
                            text: " Power"
                            color: ccView.theme.colMuted
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 10
                        }

                        Text {
                            text: ccView.batWatts >= 0 ? (ccView.batWatts.toFixed(1) + " W") : "–"
                            color: ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: ccView.batCycles >= 0 ? (ccView.batCycles + " cyc") : "–"
                        color: batHero.bright
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
            }

            // Hàng dưới: trạng thái nguồn + CPU / RAM / GPU gọn
            Rectangle {
                width: parent.width
                height: 54
                radius: 18
                color: ccView.gridWell

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    Rectangle {
                        width: 34
                        height: 34
                        radius: 17
                        anchors.verticalCenter: parent.verticalCenter
                        color: ccView.offChipBg

                        Text {
                            anchors.centerIn: parent
                            text: ccView.batteryGlyph()
                            color: batHero.bright
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 14
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 46
                        spacing: 1

                        Text {
                            text: batHero.low ? "Battery low"
                                : (ccView.batStatus === "Charging"
                                    || ccView.batStatus === "Full"
                                    ? "Plugged in" : "On battery")
                            color: batHero.low ? batHero.bright : ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: "CPU " + ccView.cpuPct + "% · RAM " + ccView.ramPct + "% ("
                                + (ccView.memTotalGb > 0 ? ccView.memUsedGb.toFixed(1) + "G" : "–")
                                + ") · GPU " + (ccView.gpuPct >= 0 ? ccView.gpuPct + "%" : "–")
                            color: ccView.theme.colMuted
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }
                }
            }
        }

        // ── Notifications (danh sách thông báo + DND + Clear) ───────────
        Column {
            visible: ccView.lastDetailKey === "notifications"
                || ccView.lastDetailKey === "dnd"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 44
                radius: 16
                color: ccView.gridWell

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: clearAllBtn.visible
                        ? clearAllBtn.left : parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: cc.notifManager.dndOn
                            ? ccView.theme.colRed : ccView.theme.colSoft

                        Text {
                            anchors.centerIn: parent
                            text: cc.notifManager.dndOn ? "󰂛" : "󰂚"
                            color: cc.notifManager.dndOn
                                ? ccView.theme.onColor(ccView.theme.colRed)
                                : ccView.theme.colMuted
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 14
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 36
                        spacing: 1

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: cc.notifManager.dndOn
                                ? ccView.theme.tr("dndLong")
                                : "Do not disturb"
                            color: ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 9
                            font.bold: true
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: cc.notifManager.dndOn
                                ? "On · notifications silenced"
                                : (cc.notifManager.count > 0
                                    ? cc.notifManager.count
                                        + (cc.notifManager.count > 1
                                            ? " active notifications"
                                            : " active notification")
                                    : "Off · banners enabled")
                            color: ccView.theme.colMuted
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 8
                        }
                    }
                }

                Rectangle {
                    id: clearAllBtn
                    visible: cc.notifManager.count > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: clearAllTxt.implicitWidth + 18
                    height: 26
                    radius: 13
                    color: clearAllArea.containsMouse
                        ? ccView.theme.colHover : ccView.theme.colSoft

                    Text {
                        id: clearAllTxt
                        anchors.centerIn: parent
                        text: "Clear all"
                        color: clearAllArea.containsMouse
                            ? ccView.theme.colRed : ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 8
                        font.bold: true
                    }

                    MouseArea {
                        id: clearAllArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cc.notifManager.clearAll()
                    }
                }
            }

            Rectangle {
                visible: cc.notifManager.count > 0
                width: parent.width
                height: Math.min(notifListCol.implicitHeight, 232) + 12
                radius: 16
                color: ccView.gridWell
                clip: true

                Flickable {
                    id: notifFlick
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                    contentWidth: width
                    contentHeight: notifListCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: contentHeight > height

                    Column {
                        id: notifListCol
                        width: notifFlick.width
                        spacing: 6

                        Repeater {
                            model: cc.notifManager.notifications

                            delegate: Item {
                                id: notifRow
                                required property var modelData

                                width: notifListCol.width
                                height: notifCard.implicitHeight

                                NotificationCard {
                                    id: notifCard
                                    width: parent.width
                                    theme: ccView.theme
                                    notification: notifRow.modelData
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: cc.notifManager.count === 0
                width: parent.width
                height: 92
                radius: 16
                color: ccView.gridWell

                Column {
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: cc.notifManager.dndOn ? "󰂛" : "󰂚"
                        color: cc.notifManager.dndOn
                            ? ccView.theme.colRed : ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 20
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: cc.notifManager.dndOn
                            ? ccView.theme.tr("dndOn")
                            : ccView.theme.tr("noNotifications")
                        color: cc.notifManager.dndOn
                            ? ccView.theme.colRed : ccView.theme.colTeal
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 10
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !cc.notifManager.dndOn
                        text: ccView.theme.tr("notifHint")
                        color: ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 8
                    }
                }
            }
        }

        // ── Wi-Fi ───────────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "wifi"
            width: parent.width
            spacing: 6

            Item {
                width: parent.width
                height: 18

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: cc.wifiOn ? "Available networks" : "Wi-Fi is off"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cc.wifiOn
                    text: "󰑐"
                    color: wifiRefreshArea.containsMouse
                        ? ccView.theme.colFg
                        : ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 12

                    MouseArea {
                        id: wifiRefreshArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ccView.refreshWifiList()
                    }
                }
            }

            Rectangle {
                visible: cc.wifiOn
                width: parent.width
                height: Math.min(Math.max(ccView.wifiNets.length, 1), 6) * 38 + 12
                radius: 16
                color: ccView.gridWell
                clip: true

                ListView {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2
                    clip: true
                    interactive: contentHeight > height
                    model: ccView.wifiNets

                    delegate: Rectangle {
                        id: netRow
                        required property var modelData
                        readonly property bool busy: ccView.wifiBusy === modelData.ssid

                        width: ListView.view.width
                        height: 38
                        radius: 11
                        color: modelData.inUse
                            ? ccView.theme.mixColor(ccView.panelBg, ccView.theme.accent, 0.22)
                            : (netArea.containsMouse
                                ? ccView.theme.colHover
                                : "transparent")

                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: ccView.signalIcon(modelData.signal)
                            color: modelData.inUse ? ccView.theme.accent : ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 14
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 28
                            anchors.right: netState.visible ? netState.left : parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: modelData.ssid
                                color: ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: (modelData.security ? modelData.security : "Open")
                                    + " · " + modelData.signal + "%"
                                color: ccView.theme.colMuted
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 8
                            }
                        }

                        Rectangle {
                            id: netState
                            visible: netRow.busy || modelData.inUse
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: netStateTxt.implicitWidth + 20
                            height: 24
                            radius: 12
                            color: ccView.theme.mixColor(ccView.gridWell,
                                ccView.theme.accent, 0.26)

                            Text {
                                id: netStateTxt
                                anchors.centerIn: parent
                                text: netRow.busy ? "Connecting…" : "Connected"
                                color: ccView.theme.accent
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 8
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: netArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!netRow.busy && !modelData.inUse)
                                    ccView.connectWifi(modelData.ssid)
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: ccView.wifiNets.length === 0
                    text: "Scanning…"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 10
                }
            }

            Rectangle {
                visible: !cc.wifiOn
                width: parent.width
                height: 54
                radius: 16
                color: ccView.gridWell

                Text {
                    anchors.centerIn: parent
                    text: "Turn on Wi-Fi to see nearby networks"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 10
                }
            }
        }

        // ── Bluetooth ───────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "bluetooth"
            width: parent.width
            spacing: 6

            Item {
                width: parent.width
                height: 18

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: cc.btOn ? "Paired devices" : "Bluetooth is off"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cc.btOn
                    text: "󰑐"
                    color: btRefreshArea.containsMouse
                        ? ccView.theme.colFg
                        : ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 12

                    MouseArea {
                        id: btRefreshArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ccView.refreshBt()
                    }
                }
            }

            Rectangle {
                visible: cc.btOn
                width: parent.width
                height: Math.min(Math.max(ccView.btDevices.length, 1), 6) * 38 + 12
                radius: 16
                color: ccView.gridWell
                clip: true

                ListView {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2
                    clip: true
                    interactive: contentHeight > height
                    model: ccView.btDevices

                    delegate: Rectangle {
                        id: btRow
                        required property var modelData

                        width: ListView.view.width
                        height: 38
                        radius: 11
                        color: modelData.connected
                            ? ccView.theme.mixColor(ccView.panelBg, ccView.theme.accent, 0.22)
                            : (btArea.containsMouse
                                ? ccView.theme.colHover
                                : "transparent")

                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.connected ? "󰂱" : "󰂯"
                            color: modelData.connected ? ccView.theme.accent : ccView.theme.colFg
                            font.family: ccView.theme.fontFamily
                            font.pixelSize: 14
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 28
                            anchors.right: btAction.visible ? btAction.left : parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: modelData.name
                                color: ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: modelData.mac
                                color: ccView.theme.colMuted
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 8
                            }
                        }

                        Rectangle {
                            id: btAction
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: btActionTxt.implicitWidth + 20
                            height: 24
                            radius: 12
                            color: modelData.connected
                                ? ccView.theme.mixColor(ccView.gridWell,
                                    ccView.theme.accent, 0.26)
                                : ccView.theme.colSoft

                            Text {
                                id: btActionTxt
                                anchors.centerIn: parent
                                text: modelData.connected ? "Connected" : "Connect"
                                color: modelData.connected
                                    ? ccView.theme.accent : ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 8
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: btArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ccView.toggleBtDevice(modelData.mac, modelData.connected)
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: ccView.btDevices.length === 0
                    text: "No paired devices"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 10
                }
            }

            Rectangle {
                visible: !cc.btOn
                width: parent.width
                height: 54
                radius: 16
                color: ccView.gridWell

                Text {
                    anchors.centerIn: parent
                    text: "Turn on Bluetooth to see paired devices"
                    color: ccView.theme.colMuted
                    font.family: ccView.theme.fontFamily
                    font.pixelSize: 10
                }
            }
        }

        // ── Sound ───────────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "sound"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 112
                radius: 16
                color: ccView.gridWell

                Column {
                    x: 12
                    y: 12
                    width: parent.width - 24
                    spacing: 10

                    ControlSlider {
                        width: parent.width
                        theme: ccView.theme
                        icon: cc.volMuted ? "󰖁" : "󰕾"
                        iconColor: cc.volMuted ? ccView.theme.colRed : ccView.theme.colMuted
                        fillColor: cc.volMuted ? ccView.theme.colMuted : ccView.theme.accent
                        valueColor: ccView.theme.colMuted
                        valuePct: cc.volPct
                        valueText: cc.volMuted ? "Mute" : (cc.volPct + "%")
                        onIconClicked: cc.toggleMute()
                        onValueSelected: function(pct) {
                            cc.setVolume(pct)
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: 17
                        color: cc.volMuted
                            ? ccView.theme.mixColor(ccView.gridWell,
                                ccView.theme.colRed, 0.30)
                            : (muteArea.containsMouse
                                ? ccView.theme.colHover
                                : ccView.theme.colSoft)
                        border.width: cc.volMuted ? 1 : 0
                        border.color: cc.volMuted
                            ? ccView.theme.mixColor(ccView.gridWell,
                                ccView.theme.colRed, 0.55)
                            : "transparent"

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: cc.volMuted ? "󰕾" : "󰖁"
                                color: cc.volMuted
                                    ? ccView.theme.colRed : ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 12
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: cc.volMuted ? "Unmute" : "Mute"
                                color: cc.volMuted
                                    ? ccView.theme.colRed : ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: muteArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: cc.toggleMute()
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Output volume of the default audio device"
                color: ccView.theme.colMuted
                font.family: ccView.theme.fontFamily
                font.pixelSize: 8
            }
        }

        // ── Night light ─────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "night"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 84
                radius: 16
                color: ccView.gridWell

                Column {
                    x: 12
                    y: 12
                    width: parent.width - 24
                    spacing: 10

                    ControlSlider {
                        width: parent.width
                        theme: ccView.theme
                        icon: "󰃛"
                        iconColor: ccView.theme.colMuted
                        fillColor: ccView.theme.colAmber
                        valueColor: ccView.theme.colMuted
                        valuePct: ((ccView.nightTemp - 2500) / 4000) * 100
                        valueText: ccView.nightTemp + "K"
                        onValueSelected: function(pct) {
                            ccView.setNightTemp(2500 + pct * 40)
                        }
                    }

                    Text {
                        width: parent.width
                        text: cc.nightOn
                            ? "Warm tint active · " + ccView.nightTemp + "K"
                            : "Turn on to apply the warm tint"
                        color: ccView.theme.colMuted
                        font.family: ccView.theme.fontFamily
                        font.pixelSize: 8
                    }
                }
            }

            Text {
                width: parent.width
                text: "Lower temperatures give a warmer, more orange screen"
                color: ccView.theme.colMuted
                font.family: ccView.theme.fontFamily
                font.pixelSize: 8
            }
        }

        // ── Game Mode / Power profile ───────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "game"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 38 * 3 + 12 + 4
                radius: 16
                color: ccView.gridWell

                Column {
                    x: 6
                    y: 6
                    width: parent.width - 12
                    spacing: 2

                    Repeater {
                        model: [
                            { id: "power-saver", label: "Power saver", icon: "󰌪", desc: "Lower power, longer battery" },
                            { id: "balanced", label: "Balanced", icon: "󰏖", desc: "Default mix of power and performance" },
                            { id: "performance", label: "Performance", icon: "󰊴", desc: "Maximum performance" }
                        ]

                        delegate: Rectangle {
                            id: profRow
                            required property var modelData
                            readonly property bool current: cc.powerProfile === modelData.id

                            width: parent.width
                            height: 38
                            radius: 11
                            color: current
                                ? ccView.theme.mixColor(ccView.gridWell,
                                    ccView.theme.accent, 0.26)
                                : (profArea.containsMouse
                                    ? ccView.theme.colHover
                                    : "transparent")
                            border.width: current ? 1 : 0
                            border.color: ccView.theme.mixColor(ccView.gridWell,
                                ccView.theme.accent, 0.62)

                            Behavior on color { ColorAnimation { duration: 110 } }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.icon
                                color: profRow.current ? ccView.theme.accent : ccView.theme.colFg
                                font.family: ccView.theme.fontFamily
                                font.pixelSize: 14
                            }

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 28
                                anchors.right: profCheck.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: modelData.label
                                    color: ccView.theme.colFg
                                    font.family: ccView.theme.fontFamily
                                    font.pixelSize: 10
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: modelData.desc
                                    color: ccView.theme.colMuted
                                    font.family: ccView.theme.fontFamily
                                    font.pixelSize: 8
                                }
                            }

                            Rectangle {
                                id: profCheck
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                radius: 9
                                color: "transparent"
                                border.width: profRow.current ? 0 : 1.5
                                border.color: profRow.current
                                    ? ccView.theme.accent : ccView.theme.colMuted

                                Behavior on color { ColorAnimation { duration: 110 } }

                                Rectangle {
                                    anchors.centerIn: parent
                                    visible: profRow.current
                                    width: 18
                                    height: 18
                                    radius: 9
                                    color: ccView.theme.accent

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: ccView.theme.onColor(ccView.theme.accent)
                                    }
                                }
                            }

                            MouseArea {
                                id: profArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ccView.setProfile(modelData.id)
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                text: "Game Mode switches the system power profile to Performance"
                color: ccView.theme.colMuted
                font.family: ccView.theme.fontFamily
                font.pixelSize: 8
            }
        }

        // ── Power menu ─────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "power"
            width: parent.width
            spacing: 8

            Rectangle {
                width: parent.width
                height: 104
                radius: 16
                color: ccView.gridWell

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: [
                            { "key": "lock", "icon": "󰌾", "vi": "Khoá", "en": "Lock" },
                            { "key": "suspend", "icon": "󰒲", "vi": "Ngủ", "en": "Sleep" },
                            { "key": "logout", "icon": "󰍃", "vi": "Đăng xuất", "en": "Logout" },
                            { "key": "reboot", "icon": "󰜉", "vi": "Khởi động", "en": "Restart" },
                            { "key": "shutdown", "icon": "󰐥", "vi": "Tắt nguồn", "en": "Shut down" }
                        ]

                        delegate: Rectangle {
                            id: powerAction

                            required property var modelData
                            readonly property bool armed: cc.confirmPowerAction === modelData.key
                            readonly property bool hovered: powerActionArea.containsMouse

                            width: 64
                            height: 76
                            radius: 14
                            color: armed
                                ? ccView.theme.colRed
                                : (hovered ? ccView.theme.colHover : ccView.theme.colSoft)
                            border.width: armed ? 0 : 1
                            border.color: ccView.theme.colBorder

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 6
                                spacing: 5

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: powerAction.modelData.icon
                                    color: powerAction.armed
                                        ? ccView.theme.onColor(ccView.theme.colRed)
                                        : (powerAction.hovered
                                            ? ccView.theme.accent : ccView.theme.colFg)
                                    font.family: ccView.theme.fontFamily
                                    font.pixelSize: 17
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: powerAction.armed
                                        ? "Sure?"
                                        : (ccView.theme.language === "vi"
                                            ? powerAction.modelData.vi
                                            : powerAction.modelData.en)
                                    color: powerAction.armed
                                        ? ccView.theme.onColor(ccView.theme.colRed)
                                        : ccView.theme.colMuted
                                    font.family: ccView.theme.fontFamily
                                    font.pixelSize: 8
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                id: powerActionArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: cc.triggerPower(powerAction.modelData.key)
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: cc.confirmPowerAction === "reboot"
                    ? "Click Restart again to confirm."
                    : (cc.confirmPowerAction === "shutdown"
                        ? "Click Shut down again to confirm."
                        : "Lock, sleep, log out or power off the machine.")
                color: cc.confirmPowerAction !== ""
                    ? ccView.theme.colRed : ccView.theme.colMuted
                font.family: ccView.theme.fontFamily
                font.pixelSize: 8
                font.bold: cc.confirmPowerAction !== ""
            }
        }

        // ── Visualizer ──────────────────────────────────────────────────
        Column {
            visible: ccView.lastDetailKey === "visualizer"
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 92
                radius: 16
                color: ccView.gridWell
                clip: true

                // Vài vệt sóng mờ hai bên để khung xem trước đỡ trống.
                Row {
                    anchors.centerIn: parent
                    spacing: 3

                    Repeater {
                        model: 44

                        Rectangle {
                            required property int index
                            width: 3
                            height: 4 + Math.abs(Math.sin(index * 0.9)) * 26
                            radius: 1.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: ccView.theme.accent
                            opacity: cc.visualizerOn
                                ? 0.16 + 0.32 * Math.abs(Math.sin(index * 0.7))
                                : 0.10
                        }
                    }
                }

                Waveform {
                    anchors.centerIn: parent
                    width: 240
                    height: 34
                    bars: 28
                    color: ccView.theme.accent
                    opacity: cc.visualizerOn ? 1 : 0.55
                    playing: cc.visualizerOn
                }
            }

            Text {
                width: parent.width
                text: cc.visualizerOn
                    ? "Audio visualizer is running"
                    : "Turn on the audio visualizer to animate audio bars"
                color: ccView.theme.colMuted
                font.family: ccView.theme.fontFamily
                font.pixelSize: 8
            }
        }
    }
}
