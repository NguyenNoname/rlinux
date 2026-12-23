import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Io
import QtQuick
import "../shared"

Item {
    id: ccWin

    required property var theme
    required property var notifManager
    property var hostWindow: null
    property var themeMenu: null
    property var settingsMenu: null
    property var wallpaperPicker: null
    property var launcher: null

    property bool isOpen: false

    readonly property bool exp: true
    readonly property int bodyPad: 18
    // Expressive (giống video): panel gọn ~400px, dính đỉnh, tự tính theo nội dung.
    // Phóng to nhẹ toàn bộ giao diện CC (1.10×) để dễ đọc hơn mà vẫn cân đối.
    readonly property real expScale: 1.10
    readonly property int panelWidth: 400
    readonly property real expPanelWidth: Math.round(panelWidth * expScale)
    readonly property real expPanelHeight: expView.implicitHeight * expScale
    readonly property int mainHeight: exp ? 464 : 430
    readonly property int headerH: exp ? 48 : 42
    readonly property int toggleH: exp ? 46 : 40
    readonly property int toggleGap: 8
    // Classic giữ đúng khoảng chừa cũ (142); Expressive tính theo nút cao hơn.
    readonly property int toggleGridH: exp ? (toggleH * 3 + toggleGap * 2) : 142
    readonly property int sliderCardH: exp ? 98 : 88
    readonly property int appearanceCardH: mainHeight - toggleGridH - sliderCardH - 20
    readonly property int mediaCardH: exp ? 160 : 150
    readonly property int weatherCardH: 66
    readonly property int calendarCardH: mainHeight - mediaCardH - weatherCardH - 20
    readonly property int colGap: exp ? 12 : 10
    readonly property int colLeft: exp ? 238 : 214
    readonly property int colMid: exp ? 272 : 244
    readonly property int colRight: panelWidth - bodyPad * 2 - colLeft - colMid - colGap * 2

    // Trạng thái hệ thống
    property int volPct: 50
    property bool volMuted: false
    property int brightPct: 60
    property bool wifiOn: true
    property bool btOn: false
    property bool nightOn: false
    property bool caffeineOn: false
    property bool obsRunning: false
    property bool visualizerOn: false
    property string powerProfile: "balanced"
    property string userName: "user"
    property string uptimeText: ""
    property string weatherTemp: "--°C"
    property string weatherCond: "Loading..."
    property string weatherCity: "Local"
    property string wifiSsid: ""
    property string confirmPowerAction: ""
    property int batteryPct: -1
    property string batteryState: ""

    // Calendar state
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()
    readonly property int todayYear: new Date().getFullYear()
    readonly property int todayMonth: new Date().getMonth()
    readonly property int todayDay: new Date().getDate()

    readonly property var activePlayer: {
        var list = Mpris.players.values
        if (!list || list.length === 0) return null
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].isPlaying) return list[i]
        }
        return list[0]
    }

    readonly property var calendarDays: {
        var firstDay = new Date(calYear, calMonth, 1).getDay()
        var offset = (firstDay === 0) ? 6 : (firstDay - 1)
        var daysInMonth = new Date(calYear, calMonth + 1, 0).getDate()
        var cells = []
        for (var i = 0; i < offset; i++) cells.push(0)
        for (var d = 1; d <= daysInMonth; d++) cells.push(d)
        while (cells.length % 7 !== 0) cells.push(0)
        return cells
    }

    readonly property string appearanceLabel: {
        if (ccWin.theme.mode === "wallpaper")
            return ccWin.theme.tr("wallpaperAccent")
        if (ccWin.theme.mode === "custom")
            return ccWin.theme.tr("customAccent")
        if (ccWin.theme.catppuccinActive && ccWin.theme.activeFlavor)
            return "Catppuccin " + ccWin.theme.activeFlavor.name
        return "Gruvbox"
    }

    // `uptime -p` trả về tiếng Anh ("27 minutes"); đổi đơn vị khi dùng tiếng Việt.
    readonly property string uptimeLabel: {
        if (ccWin.uptimeText === "")
            return ccWin.theme.tr("ready")
        var value = ccWin.uptimeText
        if (ccWin.theme.language === "vi") {
            value = value.replace(/minutes?/g, "phút")
                .replace(/hours?/g, "giờ")
                .replace(/days?/g, "ngày")
                .replace(/weeks?/g, "tuần")
        }
        return ccWin.theme.tr("up", value)
    }

    width: panelWidth
    implicitWidth: panelWidth
    // Expressive: panel dính đỉnh, cao đúng theo nội dung (369px); classic giữ 28px đệm cũ.
    implicitHeight: ccWin.expPanelHeight
    // Bán kính góc trên hiện tại của shape để nền CC khớp tuyệt đối khi morph.
    property real topCornerRadius: 0

    IdleInhibitor {
        enabled: ccWin.caffeineOn && ccWin.hostWindow !== null
        window: ccWin.hostWindow
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ccWin.toggle() }
        function open(): void { ccWin.open() }
        function openDetail(key: string): void { ccWin.openDetail(key) }
        function close(): void { ccWin.close() }
    }

    // Giữ IPC cũ để toast/thông báo vẫn mở được panel đã gộp.
    IpcHandler {
        target: "notifications"
        function toggle(): void { ccWin.toggle() }
        function open(): void { ccWin.open() }
        function close(): void { ccWin.close() }
        function toggleDnd(): void { ccWin.notifManager.dndOn = !ccWin.notifManager.dndOn }
        function clear(): void { ccWin.notifManager.clearAll() }
    }

    Timer {
        id: powerConfirmReset
        interval: 3000
        repeat: false
        onTriggered: ccWin.confirmPowerAction = ""
    }

    Process {
        id: syncProc
        running: ccWin.isOpen
        command: [Quickshell.shellDir + "/scripts/cc-info.sh", "sync"]
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split("|")
                if (p.length >= 9) {
                    ccWin.volPct = Math.max(0, Math.min(100, parseInt(p[0]) || 0))
                    ccWin.volMuted = (p[1] === "1")
                    ccWin.brightPct = Math.max(1, Math.min(100, parseInt(p[2]) || 1))
                    ccWin.wifiOn = (p[3] === "1")
                    ccWin.btOn = (p[4] === "1")
                    ccWin.nightOn = (p[5] === "1")
                    ccWin.obsRunning = (p[6] === "1")
                    ccWin.userName = p[7] || "user"
                    ccWin.uptimeText = p[8] || ""
                    ccWin.wifiSsid = p[9] || ""
                    ccWin.powerProfile = p[10] || "balanced"
                    ccWin.batteryPct = p.length > 11 ? (parseInt(p[11]) || -1) : -1
                    ccWin.batteryState = p.length > 12 ? (p[12] || "") : ""
                }
            }
        }
    }

    // Bar cần trạng thái hệ thống (pin, Wi-Fi, Bluetooth, âm lượng, độ sáng)
    // ngay cả khi CC đóng, cho cả 2 kiểu bar (island + utility).
    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!syncProc.running)
                syncProc.running = true
        }
    }

    Process {
        id: weatherProc
        running: true
        command: [Quickshell.shellDir + "/scripts/cc-info.sh", "weather"]
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split("|")
                if (p.length >= 3) {
                    ccWin.weatherTemp = p[0] || "--°C"
                    ccWin.weatherCond = p[1] || "Unknown"
                    ccWin.weatherCity = p[2] || "Local"
                }
            }
        }
    }

    // Xoá cache xong mới chạy lại weatherProc để chắc chắn lấy dữ liệu mới.
    Process {
        id: weatherRefreshClear
        command: ["sh", "-c", "rm -f /tmp/qs_weather_cache"]
        onExited: function(exitCode, exitStatus) {
            if (!weatherProc.running)
                weatherProc.running = true
        }
    }

    Timer {
        interval: 900000
        running: true
        repeat: true
        onTriggered: {
            if (!weatherProc.running) weatherProc.running = true
        }
    }

    Process { id: runProc }

    function execCmd(cmdList) { runProc.exec(cmdList) }

    function setVolume(pct) {
        var v = Math.max(0, Math.min(100, Math.round(pct)))
        ccWin.volPct = v
        ccWin.volMuted = false
        execCmd(["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (v / 100).toFixed(2)])
    }

    function toggleMute() {
        ccWin.volMuted = !ccWin.volMuted
        execCmd(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    }

    function setBrightness(pct) {
        var b = Math.max(5, Math.min(100, Math.round(pct)))
        ccWin.brightPct = b
        execCmd(["brightnessctl", "s", b + "%"])
    }

    function setNightLight(enable) {
        ccWin.nightOn = enable
        if (enable)
            execCmd(["sh", "-c", "pgrep -x hyprsunset >/dev/null 2>&1 || setsid -f hyprsunset -t 4200 >/dev/null 2>&1"])
        else
            execCmd(["sh", "-c", "pkill -x hyprsunset 2>/dev/null || true"])
    }

    function open() {
        isOpen = true
        if (!syncProc.running) syncProc.running = true
        if (!weatherProc.running) weatherProc.running = true
    }

    // Mở CC thẳng vào trang chi tiết tương ứng (Wi-Fi, pin, âm lượng…)
    // để các nút trên bar dẫn đúng menu thay vì chỉ mở trang chính.
    function openDetail(key) {
        open()
        if (expView)
            expView.detailKey = key || ""
    }

    function close() {
        isOpen = false
        confirmPowerAction = ""
    }

    function toggle() {
        if (isOpen) close()
        else open()
    }

    function openThemeMenu() {
        close()
        if (themeMenu)
            themeMenu.open()
    }

    function openSettingsMenu() {
        close()
        if (settingsMenu)
            settingsMenu.open()
    }

    function openWallpaperMenu() {
        close()
        if (wallpaperPicker)
            wallpaperPicker.open()
    }

    function refreshWeather() {
        if (!weatherRefreshClear.running)
            weatherRefreshClear.running = true
    }

    function stepMonth(delta) {
        var m = calMonth + delta
        if (m < 0) { calMonth = 11; calYear -= 1 }
        else if (m > 11) { calMonth = 0; calYear += 1 }
        else { calMonth = m }
    }

    function triggerPower(mode) {
        if (mode === "lock") {
            close()
            execCmd(["sh", "-c", "command -v hyprlock >/dev/null 2>&1 && hyprlock || swaylock"])
            return
        }
        if (mode === "suspend") {
            close()
            execCmd(["systemctl", "suspend"])
            return
        }
        if (mode === "logout") {
            close()
            execCmd(["hyprctl", "dispatch", "exit"])
            return
        }
        if (mode === "reboot" || mode === "shutdown") {
            if (confirmPowerAction !== mode) {
                confirmPowerAction = mode
                powerConfirmReset.restart()
                return
            }
            confirmPowerAction = ""
            close()
            execCmd(["systemctl", mode === "reboot" ? "reboot" : "poweroff"])
        }
    }

    // Control Center duy nhất (bản gọn theo video).
    ExpressiveControlCenter {
        id: expView
        theme: ccWin.theme
        cc: ccWin
        scale: ccWin.expScale
        transformOrigin: Item.Top
    }
}
