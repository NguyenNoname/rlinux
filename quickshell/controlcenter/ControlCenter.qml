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

    property bool isOpen: false
    readonly property int panelWidth: 760
    readonly property int mainHeight: 430

    // Trạng thái hệ thống
    property int volPct: 50
    property bool volMuted: false
    property int brightPct: 60
    property bool wifiOn: true
    property bool btOn: false
    property bool nightOn: false
    property bool caffeineOn: false
    property bool obsRunning: false
    property string userName: "user"
    property string uptimeText: ""
    property string weatherTemp: "--°C"
    property string weatherCond: "Loading..."
    property string weatherCity: "Local"
    property string confirmPowerAction: ""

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
    implicitHeight: ccBody.implicitHeight + 28

    IdleInhibitor {
        enabled: ccWin.caffeineOn && ccWin.hostWindow !== null
        window: ccWin.hostWindow
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { ccWin.toggle() }
        function open(): void { ccWin.open() }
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
                }
            }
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

    Column {
        id: ccBody
        x: 16
        y: 14
        width: parent.width - 32
        spacing: 10

        // ── Header ────────────────────────────────────────────────────────
        Rectangle {
            width: parent.width
            height: 42
            radius: ccWin.theme.radiusMd
            color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                ccWin.theme.accent.b, 0.07)
            border.width: 1
            border.color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                ccWin.theme.accent.b, 0.22)

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    width: 28
                    height: 28
                    radius: 14
                    color: ccWin.theme.colBg
                    border.width: 1
                    border.color: ccWin.theme.colTeal
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: ccWin.theme.colTeal
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: 13
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: ccWin.userName
                        color: ccWin.theme.colFg
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: ccWin.theme.fsMd
                        font.bold: true
                    }

                    Text {
                        text: ccWin.uptimeLabel
                        color: ccWin.theme.colMuted
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰖕"
                    color: ccWin.theme.colAmber
                    font.family: ccWin.theme.fontFamily
                    font.pixelSize: 16
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        text: ccWin.weatherTemp
                        color: ccWin.theme.colFg
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: ccWin.theme.fsMd
                        font.bold: true
                    }

                    Text {
                        text: ccWin.weatherCond + " · " + ccWin.weatherCity
                        color: ccWin.theme.colMuted
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                // VI / EN dùng chung state với theme menu.
                Rectangle {
                    width: 52
                    height: 24
                    radius: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: ccWin.theme.colBg
                    border.width: 1
                    border.color: ccWin.theme.colBorder

                    Row {
                        anchors.fill: parent
                        anchors.margins: 2
                        spacing: 2

                        Repeater {
                            model: ["vi", "en"]

                            delegate: Rectangle {
                                required property string modelData
                                readonly property string code: modelData
                                readonly property bool active: ccWin.theme.language === code

                                width: (parent.width - 2) / 2
                                height: parent.height
                                radius: 4
                                color: active
                                    ? Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                                        ccWin.theme.accent.b, 0.35)
                                    : "transparent"
                                border.width: active ? 1 : 0
                                border.color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                                    ccWin.theme.accent.b, 0.7)

                                Text {
                                    anchors.centerIn: parent
                                    text: code.toUpperCase()
                                    color: active ? ccWin.theme.colFg : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 8
                                    font.bold: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ccWin.theme.setLanguage(code)
                                }
                            }
                        }
                    }
                }

                Repeater {
                    model: [
                        { key: "lock", icon: "" },
                        { key: "suspend", icon: "" },
                        { key: "logout", icon: "" },
                        { key: "reboot", icon: "" },
                        { key: "shutdown", icon: "" }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool armed: ccWin.confirmPowerAction === modelData.key
                        width: 24
                        height: 24
                        radius: 6
                        color: (armed || pMouse.containsMouse) ? ccWin.theme.colHover : ccWin.theme.colBg
                        border.width: armed ? 1 : 0
                        border.color: ccWin.theme.colRed

                        Text {
                            anchors.centerIn: parent
                            text: armed ? "?" : modelData.icon
                            color: armed
                                ? ccWin.theme.colRed
                                : (pMouse.containsMouse ? ccWin.theme.colFg : ccWin.theme.colMuted)
                            font.family: ccWin.theme.fontFamily
                            font.pixelSize: 11
                            font.bold: armed
                        }

                        MouseArea {
                            id: pMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ccWin.triggerPower(modelData.key)
                        }
                    }
                }

                Rectangle {
                    width: 24
                    height: 24
                    radius: 6
                    color: closeBtn.containsMouse ? ccWin.theme.colHover : ccWin.theme.colBg

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: closeBtn.containsMouse ? ccWin.theme.colFg : ccWin.theme.colMuted
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: closeBtn
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ccWin.close()
                    }
                }
            }
        }

        // ── Main 3-column area ────────────────────────────────────────────
        Row {
            width: parent.width
            height: ccWin.mainHeight
            spacing: 10

            // Left: quick toggles, sliders, appearance
            Column {
                width: 214
                height: parent.height
                spacing: 10

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("wifi")
                        icon: ccWin.wifiOn ? "" : "󰖪"
                        active: ccWin.wifiOn
                        accentColor: ccWin.theme.colBlue
                        onToggled: {
                            ccWin.wifiOn = !ccWin.wifiOn
                            ccWin.execCmd(["nmcli", "radio", "wifi", ccWin.wifiOn ? "on" : "off"])
                        }
                    }

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("bluetooth")
                        icon: ""
                        active: ccWin.btOn
                        accentColor: ccWin.theme.colPurple
                        onToggled: {
                            ccWin.btOn = !ccWin.btOn
                            ccWin.execCmd(["bluetoothctl", "power", ccWin.btOn ? "on" : "off"])
                        }
                    }

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("night")
                        icon: "󰃛"
                        active: ccWin.nightOn
                        accentColor: ccWin.theme.colAmber
                        onToggled: ccWin.setNightLight(!ccWin.nightOn)
                    }

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("caffeine")
                        icon: "󰅶"
                        active: ccWin.caffeineOn
                        accentColor: ccWin.theme.colOrange
                        onToggled: ccWin.caffeineOn = !ccWin.caffeineOn
                    }

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("obs")
                        icon: ""
                        active: ccWin.obsRunning
                        accentColor: ccWin.theme.colRed
                        onToggled: {
                            ccWin.obsRunning = !ccWin.obsRunning
                            ccWin.execCmd(["sh", "-c", "pgrep -x obs >/dev/null || setsid -f obs >/dev/null 2>&1"])
                        }
                    }

                    QuickToggle {
                        theme: ccWin.theme
                        width: (parent.width - 8) / 2
                        height: 40
                        label: ccWin.theme.tr("dnd")
                        icon: ccWin.notifManager.dndOn ? "󰂛" : "󰂚"
                        active: ccWin.notifManager.dndOn
                        accentColor: ccWin.theme.colRed
                        onToggled: ccWin.notifManager.dndOn = !ccWin.notifManager.dndOn
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 88
                    radius: ccWin.theme.radiusMd
                    color: ccWin.theme.colSoft

                    Column {
                        x: 10
                        y: 10
                        width: parent.width - 20
                        spacing: 10

                        ControlSlider {
                            theme: ccWin.theme
                            icon: ccWin.volMuted ? "" : (ccWin.volPct > 50 ? "" : "")
                            iconColor: ccWin.theme.colMuted
                            fillColor: ccWin.volMuted ? ccWin.theme.colMuted : ccWin.theme.colTeal
                            valueColor: ccWin.theme.colMuted
                            valuePct: ccWin.volPct
                            valueText: ccWin.volMuted ? "M" : (ccWin.volPct + "%")
                            onIconClicked: {
                                ccWin.volMuted = !ccWin.volMuted
                                ccWin.execCmd(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                            }
                            onValueSelected: function(pct) {
                                ccWin.volPct = pct
                                ccWin.volMuted = false
                                ccWin.execCmd(["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume @DEFAULT_AUDIO_SINK@ " + (pct / 100).toFixed(2)])
                            }
                        }

                        ControlSlider {
                            theme: ccWin.theme
                            icon: "󰃠"
                            iconColor: ccWin.theme.colMuted
                            fillColor: ccWin.theme.colAmber
                            valueColor: ccWin.theme.colMuted
                            valuePct: ccWin.brightPct
                            valueText: ccWin.brightPct + "%"
                            minPct: 5
                            onValueSelected: function(pct) {
                                ccWin.brightPct = pct
                                ccWin.execCmd(["brightnessctl", "s", pct + "%"])
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: ccWin.mainHeight - 142 - 88 - 20
                    radius: ccWin.theme.radiusMd
                    color: ccWin.theme.colSoft
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: ccWin.theme.wallpaper !== ""
                            ? "file://" + ccWin.theme.wallpaper.replace(/ /g, "%20")
                            : ""
                        sourceSize.width: 428
                        sourceSize.height: 360
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                    }

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.05) }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
                        }
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.bottomMargin: 10
                        spacing: 3

                        Rectangle {
                            width: 26
                            height: 3
                            radius: 1.5
                            color: ccWin.theme.accent
                        }

                        Text {
                            text: ccWin.theme.tr("appearance")
                            color: "#f7f7f7"
                            font.family: ccWin.theme.fontFamily
                            font.pixelSize: ccWin.theme.fsMd
                            font.bold: true
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: ccWin.appearanceLabel + " · " + String(ccWin.theme.accent).toUpperCase()
                            color: Qt.rgba(1, 1, 1, 0.72)
                            font.family: ccWin.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ccWin.openThemeMenu()
                    }
                }
            }

            // Middle: media, weather, calendar
            Column {
                width: 244
                height: parent.height
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: 150
                    radius: ccWin.theme.radiusMd
                    color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                        ccWin.theme.accent.b, 0.06)
                    border.width: 1
                    border.color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                        ccWin.theme.accent.b, 0.16)

                    Column {
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 7

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: 44
                                height: 44
                                radius: 8
                                color: ccWin.theme.colBg
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: ccWin.activePlayer ? (ccWin.activePlayer.trackArtUrl || "") : ""
                                    fillMode: Image.PreserveAspectCrop
                                    visible: status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰎈"
                                    color: ccWin.theme.colTeal
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 18
                                    visible: !ccWin.activePlayer || !ccWin.activePlayer.trackArtUrl
                                }
                            }

                            Column {
                                width: parent.width - 52
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: ccWin.activePlayer && ccWin.activePlayer.trackTitle
                                        ? ccWin.activePlayer.trackTitle
                                        : ccWin.theme.tr("noMedia")
                                    color: ccWin.theme.colFg
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: ccWin.theme.fsMd
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: ccWin.activePlayer && ccWin.activePlayer.trackArtist
                                        ? ccWin.activePlayer.trackArtist
                                        : ccWin.theme.tr("nothingPlaying")
                                    color: ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }
                        }

                        Item { width: 1; height: 5 }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 14

                            Rectangle {
                                width: 30; height: 30; radius: 15
                                color: prevM.containsMouse ? ccWin.theme.colHover : ccWin.theme.colBg
                                Text {
                                    anchors.centerIn: parent; text: "󰒮"
                                    color: ccWin.theme.colFg; font.family: ccWin.theme.fontFamily; font.pixelSize: 14
                                }
                                MouseArea {
                                    id: prevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { if (ccWin.activePlayer && ccWin.activePlayer.canGoPrevious) ccWin.activePlayer.previous() }
                                }
                            }

                            Rectangle {
                                width: 34; height: 34; radius: 17
                                color: ccWin.theme.colTeal
                                Text {
                                    anchors.centerIn: parent
                                    text: (ccWin.activePlayer && ccWin.activePlayer.isPlaying) ? "󰏤" : "󰐊"
                                    color: ccWin.theme.colBg; font.family: ccWin.theme.fontFamily; font.pixelSize: 15
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { if (ccWin.activePlayer && ccWin.activePlayer.canTogglePlaying) ccWin.activePlayer.togglePlaying() }
                                }
                            }

                            Rectangle {
                                width: 30; height: 30; radius: 15
                                color: nextM.containsMouse ? ccWin.theme.colHover : ccWin.theme.colBg
                                Text {
                                    anchors.centerIn: parent; text: "󰒭"
                                    color: ccWin.theme.colFg; font.family: ccWin.theme.fontFamily; font.pixelSize: 14
                                }
                                MouseArea {
                                    id: nextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { if (ccWin.activePlayer && ccWin.activePlayer.canGoNext) ccWin.activePlayer.next() }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 66
                    radius: ccWin.theme.radiusMd
                    color: Qt.rgba(ccWin.theme.colAmber.r, ccWin.theme.colAmber.g,
                        ccWin.theme.colAmber.b, 0.06)
                    border.width: 1
                    border.color: Qt.rgba(ccWin.theme.colAmber.r, ccWin.theme.colAmber.g,
                        ccWin.theme.colAmber.b, 0.18)

                    Row {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰖕"
                            color: ccWin.theme.colAmber
                            font.family: ccWin.theme.fontFamily
                            font.pixelSize: 22
                        }

                        Column {
                            width: parent.width - 34
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: ccWin.weatherTemp
                                color: ccWin.theme.colFg
                                font.family: ccWin.theme.fontFamily
                                font.pixelSize: 15
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: ccWin.weatherCond + " · " + ccWin.weatherCity
                                color: ccWin.theme.colMuted
                                font.family: ccWin.theme.fontFamily
                                font.pixelSize: 9
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: ccWin.mainHeight - 150 - 66 - 20
                    radius: ccWin.theme.radiusMd
                    color: ccWin.theme.colSoft

                    Column {
                        id: calCol
                        x: 8
                        y: 8
                        width: parent.width - 16
                        spacing: 6

                        Item {
                            width: parent.width
                            height: 20

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: ccWin.theme.monthNames[ccWin.calMonth] + " " + ccWin.calYear
                                color: ccWin.theme.accent
                                font.family: ccWin.theme.fontFamily
                                font.pixelSize: ccWin.theme.fsSm
                                font.bold: true
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                Text {
                                    text: "‹"
                                    color: calPrev.containsMouse ? ccWin.theme.colFg : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 14
                                    MouseArea {
                                        id: calPrev
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ccWin.stepMonth(-1)
                                    }
                                }
                                Text {
                                    text: "›"
                                    color: calNext.containsMouse ? ccWin.theme.colFg : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 14
                                    MouseArea {
                                        id: calNext
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ccWin.stepMonth(1)
                                    }
                                }
                            }
                        }

                        Grid {
                            width: parent.width
                            columns: 7
                            rowSpacing: 1

                            Repeater {
                                model: ccWin.theme.weekdayLabels
                                delegate: Text {
                                    required property string modelData
                                    width: parent.width / 7
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }

                            Repeater {
                                model: ccWin.calendarDays
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool isToday: modelData > 0
                                        && ccWin.calYear === ccWin.todayYear
                                        && ccWin.calMonth === ccWin.todayMonth
                                        && modelData === ccWin.todayDay

                                    width: parent.width / 7
                                    height: 18
                                    radius: 5
                                    color: isToday ? ccWin.theme.colTeal : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData > 0 ? modelData : ""
                                        color: isToday ? ccWin.theme.colBg : ccWin.theme.colFg
                                        font.family: ccWin.theme.fontFamily
                                        font.pixelSize: 10
                                        font.bold: isToday
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Right: merged notifications
            Column {
                width: 250
                height: parent.height
                spacing: 8

                Item {
                    width: parent.width
                    height: 24

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: ccWin.notifManager.count > 0
                            ? ccWin.theme.tr("notificationsCount", ccWin.notifManager.count)
                            : ccWin.theme.tr("notifications")
                        color: ccWin.theme.colFg
                        font.family: ccWin.theme.fontFamily
                        font.pixelSize: ccWin.theme.fsMd
                        font.bold: true
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: ccWin.theme.gapSm

                        Rectangle {
                            readonly property bool on: ccWin.notifManager.dndOn
                            width: dndRow.implicitWidth + 14
                            height: 22
                            radius: 11
                            color: on ? ccWin.theme.colRed : ccWin.theme.colSoft
                            border.width: 1
                            border.color: on ? ccWin.theme.colRed : ccWin.theme.colBorder

                            Behavior on color { ColorAnimation { duration: 140 } }

                            Row {
                                id: dndRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: ccWin.notifManager.dndOn ? "󰂛" : "󰂚"
                                    color: ccWin.notifManager.dndOn
                                        ? ccWin.theme.colBg
                                        : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 10
                                }

                                Text {
                                    text: ccWin.theme.tr("dnd")
                                    color: ccWin.notifManager.dndOn
                                        ? ccWin.theme.colBg
                                        : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ccWin.notifManager.dndOn = !ccWin.notifManager.dndOn
                            }
                        }

                        Rectangle {
                            visible: ccWin.notifManager.count > 0
                            width: clearTxt.implicitWidth + 10
                            height: 22
                            radius: 6
                            color: clearArea.containsMouse
                                ? ccWin.theme.colHover
                                : "transparent"

                            Text {
                                id: clearTxt
                                anchors.centerIn: parent
                                text: ccWin.theme.tr("clear")
                                color: clearArea.containsMouse
                                    ? ccWin.theme.colRed
                                    : ccWin.theme.colMuted
                                font.family: ccWin.theme.fontFamily
                                font.pixelSize: ccWin.theme.fsXs
                                font.bold: true
                            }

                            MouseArea {
                                id: clearArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ccWin.notifManager.clearAll()
                            }
                        }
                    }
                }

                Flickable {
                    id: notifFlick
                    width: parent.width
                    height: parent.height - 32
                    clip: true
                    contentWidth: width
                    contentHeight: notifColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: notifColumn
                        width: parent.width
                        spacing: 8

                        Rectangle {
                            visible: ccWin.notifManager.count === 0
                            width: parent.width
                            height: Math.max(120, notifFlick.height - 4)
                            radius: ccWin.theme.radiusMd
                            color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                                ccWin.theme.accent.b, 0.05)
                            border.width: 1
                            border.color: Qt.rgba(ccWin.theme.accent.r, ccWin.theme.accent.g,
                                ccWin.theme.accent.b, 0.14)

                            Column {
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: ccWin.notifManager.dndOn ? "󰂛" : "󰂚"
                                    color: ccWin.notifManager.dndOn
                                        ? ccWin.theme.colRed
                                        : ccWin.theme.colMuted
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 22
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    opacity: ccWin.notifManager.dndOn ? 1 : 0.55
                                    text: ccWin.notifManager.dndOn
                                        ? ccWin.theme.tr("dndOn")
                                        : ccWin.theme.tr("noNotifications")
                                    color: ccWin.notifManager.dndOn
                                        ? ccWin.theme.colRed
                                        : ccWin.theme.colTeal
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: ccWin.theme.fsSm
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: !ccWin.notifManager.dndOn
                                    text: ccWin.theme.tr("notifHint")
                                    color: ccWin.theme.colMuted
                                    opacity: 0.55
                                    font.family: ccWin.theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }
                        }

                        Repeater {
                            model: ccWin.notifManager.notifications

                            delegate: Item {
                                required property var modelData
                                width: notifColumn.width
                                height: notifCard.implicitHeight

                                NotificationCard {
                                    id: notifCard
                                    width: parent.width
                                    theme: ccWin.theme
                                    notification: modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
