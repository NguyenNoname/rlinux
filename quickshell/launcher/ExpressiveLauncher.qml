import QtQuick
import Quickshell
import Quickshell.Io
import "../shared"

// Launcher kiểu video (chỉ style "Giống video"):
// - Sheet tối dính đáy màn hình, bo 2 góc trên, rộng 580px.
// - Ô tìm kiếm pill; khi vào mode sẽ có chip icon + tên mode + badge số kết quả.
// - Mặc định: “Most used” 4×2 + thẻ chi tiết bên phải + thanh 10 mode (2×5) + hints.
// - Mode: Calculator, Emoji, Command, Files, Actions, Go to, Windows, Web search,
//   Clipboard, Keybinds — mỗi mode có danh sách + thẻ chi tiết + hints riêng.
Item {
    id: view

    required property var theme
    required property var state
    property var apps: []
    property int selectedIndex: 0
    property string query: ""

    signal queryEdited(string text)
    signal navigate(int delta)
    signal launchRequested()
    signal launchAt(int index)
    signal hoverIndex(int index)
    signal closeRequested()

    // ── Trạng thái mode ────────────────────────────────────────────────
    property string mode: "apps"
    property int modeSelected: 0
    property string clipText: ""

    readonly property bool darkExp: theme.expressiveDark
    readonly property bool modeActive: mode !== "apps"
    readonly property bool isListMode: ["command", "files", "actions", "goto",
        "windows", "web", "clipboard", "keybinds"].indexOf(mode) !== -1
    readonly property bool isSearching: query.trim() !== ""
    readonly property int maxTiles: 8
    readonly property int page: Math.floor(selectedIndex / maxTiles)
    readonly property var pageApps: apps.slice(page * maxTiles, page * maxTiles + maxTiles)
    readonly property var currentApp: apps.length > 0
        ? apps[Math.min(selectedIndex, apps.length - 1)]
        : null

    // ── Màu theo pixel video ───────────────────────────────────────────
    readonly property color panelBg: darkExp ? "#081018" : theme.colBg
    readonly property color searchBg: darkExp
        ? "#3d4062"
        : theme.mixColor(theme.colSoft, theme.accent, 0.25)
    readonly property color searchChip: darkExp
        ? "#12486e"
        : theme.mixColor(theme.colWell, theme.accent, 0.60)
    readonly property color paleFill: darkExp ? "#adc8f8" : theme.colAccentSoft
    readonly property color paleInk: darkExp ? "#0b2b52" : theme.onAccentSoft
    readonly property color selFill: darkExp ? "#adc8f8" : theme.colAccentSoft
    readonly property color selInk: darkExp ? "#0b2b52" : theme.onAccentSoft
    readonly property color detailA: darkExp ? "#125e92" : theme.mixColor(theme.colSoft, theme.accent, 0.58)
    readonly property color detailB: darkExp ? "#0a4b78" : theme.mixColor(theme.colWell, theme.accent, 0.46)
    readonly property color keycapBg: darkExp ? "#282c35" : theme.colRaised
    readonly property color keycapInk: darkExp ? "#d9dde6" : theme.colFg
    readonly property color modeChipBg: darkExp ? "#3a3d55" : theme.colRaised
    readonly property color modeChipBorder: darkExp ? "#4b4f6c" : theme.colBorder
    readonly property color rowIconBg: darkExp ? "#adc8f8" : theme.mixColor(theme.colSoft, theme.accent, 0.45)
    readonly property color rowIconInk: darkExp ? "#0b2b52" : theme.onColor(rowIconBg)
    readonly property color faintInk: Qt.rgba(1, 1, 1, 0.58)
    readonly property color softInk: Qt.rgba(1, 1, 1, 0.86)

    // ── Kích thước (đo từ video 1092×614, nhân 1.2509 cho màn 1366) ────
    // Panel apps 329px; Files 368px; Emoji 280px; Calculator/Windows 264px.
    readonly property int pad: 11
    readonly property int panelW: 580
    readonly property int searchH: 36
    readonly property int contentH: {
        switch (view.mode) {
        case "files": return 278
        case "emoji": return 190
        case "calculator": return 174
        case "windows": return 174
        case "apps": return 168
        default: return 240
        }
    }
    readonly property int modeBarH: 65
    readonly property int hintH: 16
    readonly property int panelH: pad + searchH + 8 + contentH + 8
        + (modeActive ? 0 : modeBarH + 6) + hintH + pad
    readonly property int detailW: 190
    readonly property int leftW: panelW - pad * 2 - detailW - 12

    // ── Danh sách mode (2 hàng × 5 cột như video) ─────────────────────
    readonly property var modes: [
        { "id": "calculator", "label": "Calculator", "icon": "󰃬", "key": "=" },
        { "id": "emoji", "label": "Emoji", "icon": "󰞅", "key": ";)" },
        { "id": "command", "label": "Command", "icon": "󰆍", "key": ":" },
        { "id": "files", "label": "Files", "icon": "󰈙", "key": "/" },
        { "id": "actions", "label": "Actions", "icon": "󱐋", "key": "!" },
        { "id": "goto", "label": "Go to", "icon": "󰋜", "key": "@" },
        { "id": "windows", "label": "Windows", "icon": "󰖲", "key": "~" },
        { "id": "web", "label": "Web search", "icon": "󰖟", "key": "?" },
        { "id": "clipboard", "label": "Clipboard", "icon": "󰅍", "key": "." },
        { "id": "keybinds", "label": "Keybinds", "icon": "󰌌", "key": "#" }
    ]

    readonly property var activeMode: {
        for (var i = 0; i < modes.length; i++)
            if (modes[i].id === view.mode)
                return modes[i]
        return modes[0]
    }

    readonly property string placeholderText: {
        switch (view.mode) {
        case "calculator": return "2^10 · 15% of 80 · 5 km to mi"
        case "emoji": return "fire · heart · thumbs"
        case "files": return "invoice pdf · notes"
        case "windows": return "firefox · kitty"
        case "web": return "Search the web…"
        case "clipboard": return "Search clipboard…"
        case "keybinds": return "Search keybinds…"
        case "actions": return "Search actions…"
        case "command": return "Type a command…"
        case "goto": return "Go to folder…"
        default: return "Search apps, files, actions…"
        }
    }

    // ── Dữ liệu cho từng mode ─────────────────────────────────────────
    readonly property var filesList: [
        { "title": "1345325.png", "sub": "~/Downloads", "icon": "󰋩", "path": "~/Downloads", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" },
        { "title": "1345215.png", "sub": "~/Downloads", "icon": "󰋩", "path": "~/Downloads", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" },
        { "title": "Lantern Bearer in the Moonlit Ruins.png", "sub": "~/Downloads", "icon": "󰋩", "path": "~/Downloads", "status": "Image · 2.4 MB", "action": "file", "right": "Open" },
        { "title": "Screenshot_2026-12-04_21-52-57.png", "sub": "~/Pictures/Screenshots", "icon": "󰋩", "path": "~/Pictures/Screenshots", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" },
        { "title": "Warrior Beneath the Crimson Citadel.png", "sub": "~/Downloads", "icon": "󰋩", "path": "~/Downloads", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" },
        { "title": "Screenshot_2026-12-04_21-52-28.png", "sub": "~/Pictures/Screenshots", "icon": "󰋩", "path": "~/Pictures/Screenshots", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" },
        { "title": "Bell of the Blue Ruined Cathedral.png", "sub": "~/Downloads", "icon": "󰋩", "path": "~/Downloads", "status": "No longer there (moved or deleted)", "action": "file", "right": "Open" }
    ]

    readonly property var actionsList: [
        { "title": "Lock", "sub": "Lock the screen", "icon": "󰌾", "status": "Session", "action": "lock", "right": "Run" },
        { "title": "Suspend", "sub": "Suspend the system", "icon": "󰒲", "status": "Power", "action": "suspend", "right": "Run" },
        { "title": "Log out", "sub": "End the current session", "icon": "󰍃", "status": "Session", "action": "logout", "right": "Run" },
        { "title": "Restart", "sub": "Reboot the system", "icon": "󰜉", "status": "Power", "action": "reboot", "right": "Run" },
        { "title": "Shut down", "sub": "Power off the system", "icon": "󰐥", "status": "Power", "action": "shutdown", "right": "Run" },
        { "title": "Screenshot", "sub": "Capture an area of the screen", "icon": "󰄀", "status": "Tool", "action": "screenshot", "right": "Run" }
    ]

    readonly property var commandList: [
        { "title": "Open Settings", "sub": "quickshell settings", "icon": "󰒓", "status": "Quickshell", "action": "settings", "right": "Run" },
        { "title": "Open Design Studio", "sub": "themes, colours and shapes", "icon": "󰏘", "status": "Quickshell", "action": "theme", "right": "Run" },
        { "title": "Open Control Center", "sub": "quick settings panel", "icon": "󰒓", "status": "Quickshell", "action": "cc", "right": "Run" },
        { "title": "Clear notifications", "sub": "dismiss all notifications", "icon": "󰂛", "status": "Quickshell", "action": "clear", "right": "Run" },
        { "title": "Take screenshot", "sub": "select an area with slurp", "icon": "󰄀", "status": "Tool", "action": "screenshot", "right": "Run" }
    ]

    readonly property var gotoList: [
        { "title": "Home", "sub": "~", "icon": "󰋜", "status": "Folder", "action": "folder", "full": "~", "right": "Open" },
        { "title": "Downloads", "sub": "~/Downloads", "icon": "󰉍", "status": "Folder", "action": "folder", "full": "~/Downloads", "right": "Open" },
        { "title": "Pictures", "sub": "~/Pictures", "icon": "󰋩", "status": "Folder", "action": "folder", "full": "~/Pictures", "right": "Open" },
        { "title": "Documents", "sub": "~/Documents", "icon": "󰈙", "status": "Folder", "action": "folder", "full": "~/Documents", "right": "Open" },
        { "title": "Music", "sub": "~/Music", "icon": "󰝚", "status": "Folder", "action": "folder", "full": "~/Music", "right": "Open" },
        { "title": "Videos", "sub": "~/Videos", "icon": "󰕧", "status": "Folder", "action": "folder", "full": "~/Videos", "right": "Open" }
    ]

    readonly property var webList: [
        { "title": "Google", "sub": "google.com/search", "icon": "󰖟", "status": "Search engine", "action": "url", "url": "https://www.google.com/search?q=", "right": "Search" },
        { "title": "YouTube", "sub": "youtube.com/results", "icon": "󰗃", "status": "Video", "action": "url", "url": "https://www.youtube.com/results?search_query=", "right": "Search" },
        { "title": "GitHub", "sub": "github.com/search", "icon": "󰊤", "status": "Code", "action": "url", "url": "https://github.com/search?q=", "right": "Search" },
        { "title": "Wikipedia", "sub": "en.wikipedia.org", "icon": "󰖬", "status": "Encyclopedia", "action": "url", "url": "https://en.wikipedia.org/w/index.php?search=", "right": "Search" },
        { "title": "Arch Wiki", "sub": "wiki.archlinux.org", "icon": "󰣇", "status": "Documentation", "action": "url", "url": "https://wiki.archlinux.org/index.php?search=", "right": "Search" }
    ]

    readonly property var windowsList: [
        { "title": "Glass Animals - Heat Waves", "sub": "Spotify (Launcher) · 󰓃 magic", "icon": "󰝚", "path": "Workspace 1", "status": "Playing · Media window", "action": "none", "right": "Switch" }
    ]

    readonly property var keybindsList: [
        { "title": "Super + A", "sub": "Open the app launcher", "icon": "󰌌", "status": "Launcher", "action": "none", "right": "Keys" },
        { "title": "Super + C", "sub": "Toggle Control Center", "icon": "󰌌", "status": "Control Center", "action": "none", "right": "Keys" },
        { "title": "Super + N", "sub": "Toggle notifications", "icon": "󰌌", "status": "Notifications", "action": "none", "right": "Keys" },
        { "title": "Super + W", "sub": "Open the wallpaper picker", "icon": "󰌌", "status": "Wallpaper", "action": "none", "right": "Keys" },
        { "title": "Super + comma", "sub": "Open Settings", "icon": "󰌌", "status": "Settings", "action": "none", "right": "Keys" },
        { "title": "Escape", "sub": "Close launcher or go back", "icon": "󰌌", "status": "Launcher", "action": "none", "right": "Keys" }
    ]

    readonly property var emojis: [
        { "e": "💀", "n": "skull" }, { "e": "😀", "n": "grinning face" }, { "e": "😃", "n": "smiley" },
        { "e": "😄", "n": "smile" }, { "e": "😁", "n": "grin" }, { "e": "😆", "n": "laughing" },
        { "e": "😅", "n": "sweat smile" }, { "e": "😂", "n": "joy" }, { "e": "🤣", "n": "rofl" },
        { "e": "☺️", "n": "relaxed" }, { "e": "😊", "n": "blush" }, { "e": "😇", "n": "innocent" },
        { "e": "🙂", "n": "slight smile" }, { "e": "🙃", "n": "upside down" }, { "e": "😉", "n": "wink" },
        { "e": "😌", "n": "relieved" }, { "e": "😍", "n": "heart eyes" }, { "e": "🥰", "n": "smiling hearts" },
        { "e": "😘", "n": "kissing heart" }, { "e": "😗", "n": "kissing" }, { "e": "😙", "n": "kissing smile" },
        { "e": "😚", "n": "kissing closed eyes" }, { "e": "😋", "n": "yum" }, { "e": "😛", "n": "stuck out tongue" },
        { "e": "😝", "n": "squinting tongue" }, { "e": "😜", "n": "wink tongue" }, { "e": "🤪", "n": "zany" },
        { "e": "🤨", "n": "raised eyebrow" }, { "e": "🧐", "n": "monocle" }, { "e": "🤓", "n": "nerd" },
        { "e": "😎", "n": "sunglasses" }, { "e": "🥳", "n": "partying" }, { "e": "😏", "n": "smirk" },
        { "e": "😒", "n": "unamused" }, { "e": "😞", "n": "disappointed" }, { "e": "😔", "n": "pensive" },
        { "e": "😟", "n": "worried" }, { "e": "😕", "n": "confused" }, { "e": "🙁", "n": "slightly sad" },
        { "e": "😣", "n": "persevere" }, { "e": "😖", "n": "confounded" }, { "e": "😫", "n": "tired" },
        { "e": "😩", "n": "weary" }, { "e": "🥺", "n": "pleading" }, { "e": "😢", "n": "cry" },
        { "e": "😭", "n": "sob" }, { "e": "😤", "n": "triumph" }, { "e": "😠", "n": "angry" },
        { "e": "😡", "n": "rage" }, { "e": "🤯", "n": "exploding head" }, { "e": "😳", "n": "flushed" },
        { "e": "🥵", "n": "hot" }, { "e": "🥶", "n": "cold" }, { "e": "😱", "n": "scream" },
        { "e": "😨", "n": "fearful" }, { "e": "😰", "n": "anxious" }, { "e": "🤗", "n": "hugging" },
        { "e": "🤔", "n": "thinking" }, { "e": "🤭", "n": "hand over mouth" }, { "e": "🤫", "n": "shushing" }
    ]

    readonly property var emojiFiltered: {
        var q = view.query.trim().toLowerCase()
        if (q === "")
            return view.emojis
        return view.emojis.filter(function(x) {
            return x.n.indexOf(q) !== -1 || x.e.indexOf(q) !== -1
        })
    }

    readonly property var clipList: {
        var t = view.clipText.trim()
        if (t === "")
            return [{ "title": "Clipboard is empty", "sub": "Copy something to see it here",
                "icon": "󰅍", "path": "", "status": "", "action": "none", "right": "" }]
        return [{ "title": t.length > 46 ? t.slice(0, 45) + "…" : t,
            "sub": "Current clipboard · Enter to copy", "icon": "󰅍", "path": "",
            "status": t.length + " characters", "action": "clip", "right": "Copy" }]
    }

    readonly property var modeItems: {
        var q = view.query.trim().toLowerCase()
        var src = []
        switch (view.mode) {
        case "files": src = view.filesList; break
        case "actions": src = view.actionsList; break
        case "command": src = view.commandList; break
        case "goto": src = view.gotoList; break
        case "web": src = view.webList; break
        case "windows": src = view.windowsList; break
        case "clipboard": src = view.clipList; break
        case "keybinds": src = view.keybindsList; break
        default: return []
        }
        if (q === "")
            return src
        return src.filter(function(x) {
            return (x.title + " " + (x.sub || "") + " " + (x.status || "")).toLowerCase().indexOf(q) !== -1
        })
    }

    readonly property var currentModeItem: modeItems.length > 0
        ? modeItems[Math.min(modeSelected, modeItems.length - 1)]
        : null

    readonly property var currentEmoji: emojiFiltered.length > 0
        ? emojiFiltered[Math.min(modeSelected, emojiFiltered.length - 1)]
        : null

    readonly property string modeCountText: {
        switch (view.mode) {
        case "calculator": return view.calcResult.ok ? "1" : "0"
        case "emoji": return view.query.trim() === "" ? "1923" : ("" + view.emojiFiltered.length)
        case "files": return view.query.trim() === "" ? "30" : ("" + view.modeItems.length)
        case "windows": return "1"
        default: return "" + view.modeItems.length
        }
    }

    readonly property var hints: {
        if (!view.modeActive)
            return [["↓↑←→", "move"], ["Enter", "launch"], ["Ctrl+P", "pin"],
                ["Alt+←→", "move a pin"], ["Esc", "close"]]
        if (view.mode === "calculator")
            return [["Enter", "copy"], ["Ans", "the last result"],
                ["Backspace", "back to apps"], ["Esc", "close"]]
        if (view.mode === "emoji")
            return [["←↑↓→", "move"], ["Enter", "type and copy"],
                ["Backspace", "back to apps"], ["Esc", "close"]]
        if (view.mode === "files")
            return [["Enter", "open"], ["Ctrl+Enter", "as folder"],
                ["Alt+Enter", "copy the path"], ["Backspace", "back to apps"], ["Esc", "close"]]
        if (view.mode === "windows")
            return [["↑↓", "move"], ["Enter", "switch"],
                ["Backspace", "back to apps"], ["Esc", "close"]]
        return [["↑↓", "move"], ["Enter", "select"],
            ["Backspace", "back to apps"], ["Esc", "close"]]
    }

    // ── Calculator ─────────────────────────────────────────────────────
    function evalMath(src) {
        var s = src.replace(/\s+/g, "")
        var pos = 0
        function peek() { return s.charAt(pos) }
        function parseExpr() {
            var v = parseTerm()
            while (peek() === "+" || peek() === "-") {
                var op = s.charAt(pos++)
                var r = parseTerm()
                v = op === "+" ? v + r : v - r
            }
            return v
        }
        function parseTerm() {
            var v = parsePower()
            while (peek() === "*" || peek() === "/") {
                var op = s.charAt(pos++)
                var r = parsePower()
                v = op === "*" ? v * r : v / r
            }
            return v
        }
        function parsePower() {
            var v = parseUnary()
            if (peek() === "^") {
                pos++
                return Math.pow(v, parsePower())
            }
            return v
        }
        function parseUnary() {
            if (peek() === "-") { pos++; return -parseUnary() }
            if (peek() === "+") { pos++; return parseUnary() }
            return parsePrimary()
        }
        function parsePrimary() {
            if (peek() === "(") {
                pos++
                var v = parseExpr()
                if (peek() !== ")")
                    throw "bad"
                pos++
                return v
            }
            var start = pos
            while (pos < s.length && /[0-9.]/.test(s.charAt(pos)))
                pos++
            if (start === pos)
                throw "bad"
            return parseFloat(s.slice(start, pos))
        }
        var out = parseExpr()
        if (pos !== s.length || !isFinite(out))
            throw "bad"
        return out
    }

    readonly property var calcResult: {
        var raw = view.query.trim()
        if (raw === "")
            return { "ok": false, "text": "", "expr": "" }
        try {
            var t = raw.toLowerCase().replace(/,/g, "")
            var m = t.match(/^(-?\d+(?:\.\d+)?)\s*(km|mi|kg|lb|lbs|m|ft|°c|c|°f|f)\s*(?:to|in)\s*(km|mi|kg|lb|lbs|m|ft|°c|c|°f|f)$/)
            if (m) {
                var val = parseFloat(m[1])
                var from = m[2].replace("°", "")
                var to = m[3].replace("°", "")
                var km = from === "km" ? val : (from === "mi" ? val * 1.609344 : (from === "m" ? val / 1000 : (from === "ft" ? val * 0.0003048 : val)))
                var res
                if (to === "km") res = km
                else if (to === "mi") res = km / 1.609344
                else if (to === "m") res = km * 1000
                else if (to === "ft") res = km / 0.0003048
                else if (from === "kg" && (to === "lb" || to === "lbs")) res = val * 2.2046226
                else if ((from === "lb" || from === "lbs") && to === "kg") res = val / 2.2046226
                else if (from === "c" && to === "f") res = val * 9 / 5 + 32
                else if (from === "f" && to === "c") res = (val - 32) * 5 / 9
                else res = val
                return { "ok": true, "text": formatNumber(res), "expr": raw }
            }
            t = t.replace(/(\d+(?:\.\d+)?)\s*%\s*of\s*/g, "($1/100)*")
            t = t.replace(/(\d+(?:\.\d+)?)\s*%/g, "($1/100)")
            t = t.replace(/×/g, "*").replace(/÷/g, "/")
            var v = evalMath(t)
            return { "ok": true, "text": formatNumber(v), "expr": raw }
        } catch (e) {
            return { "ok": false, "text": "", "expr": raw }
        }
    }

    function formatNumber(v) {
        if (Math.abs(v - Math.round(v)) < 1e-9)
            return "" + Math.round(v)
        return ("" + (Math.round(v * 1e6) / 1e6))
    }

    // ── Điều khiển mode ───────────────────────────────────────────────
    function setMode(m) {
        view.mode = m
        view.modeSelected = 0
        if (searchInput.text !== "")
            searchInput.text = ""
        view.queryEdited("")
        if (m === "clipboard") {
            view.clipText = ""
            clipRead.running = false
            clipRead.running = true
        }
        Qt.callLater(function() { searchInput.forceActiveFocus() })
    }

    function setQuery(t) {
        searchInput.text = t
        Qt.callLater(function() { searchInput.forceActiveFocus() })
    }

    function selectModeItem(i) {
        var n = view.mode === "emoji" ? view.emojiFiltered.length : view.modeItems.length
        if (n <= 0) {
            view.modeSelected = 0
            return
        }
        view.modeSelected = ((i % n) + n) % n
    }

    function handleArrow(key) {
        if (!view.modeActive) {
            if (key === Qt.Key_Up) view.navigate(-4)
            else if (key === Qt.Key_Down) view.navigate(4)
            else if (key === Qt.Key_Left && view.query === "") view.navigate(-1)
            else if (key === Qt.Key_Right && view.query === "") view.navigate(1)
            return
        }
        if (view.mode === "emoji") {
            if (key === Qt.Key_Left) selectModeItem(view.modeSelected - 1)
            else if (key === Qt.Key_Right) selectModeItem(view.modeSelected + 1)
            else if (key === Qt.Key_Up) selectModeItem(view.modeSelected - 10)
            else if (key === Qt.Key_Down) selectModeItem(view.modeSelected + 10)
            return
        }
        if (key === Qt.Key_Up) selectModeItem(view.modeSelected - 1)
        else if (key === Qt.Key_Down) selectModeItem(view.modeSelected + 1)
    }

    function copyText(text) {
        if (text === "")
            return
        runCmd(["wl-copy", text])
    }

    function runCmd(args) {
        execProc.command = args
        execProc.running = false
        execProc.running = true
    }

    function activate() {
        if (!view.modeActive) {
            view.launchRequested()
            return
        }
        if (view.mode === "calculator") {
            if (view.calcResult.ok)
                copyText(view.calcResult.text)
            return
        }
        if (view.mode === "emoji") {
            if (view.currentEmoji)
                copyText(view.currentEmoji.e)
            return
        }
        var item = view.currentModeItem
        if (!item)
            return
        var a = item.action || ""
        if (a === "none" || a === "")
            return
        if (a === "clip") {
            copyText(view.clipText.trim())
            view.closeRequested()
            return
        }
        if (a === "url") {
            runCmd(["xdg-open", item.url + encodeURIComponent(view.query.trim())])
            view.closeRequested()
            return
        }
        if (a === "folder" || a === "file") {
            var full = item.full || item.path || ""
            if (item.title.indexOf("/") === -1 && a === "file")
                full = full + "/" + item.title
            full = full.replace("~/", "$HOME/")
            if (full === "$HOME/")
                full = "$HOME"
            runCmd(["sh", "-c", "p=\"" + full + "\"; [ -e \"$p\" ] && xdg-open \"$p\""])
            view.closeRequested()
            return
        }
        if (a === "screenshot") {
            view.closeRequested()
            runCmd(["sh", "-c", "mkdir -p \"$HOME/Pictures/Screenshots\"; grim -g \"$(slurp)\" \"$HOME/Pictures/Screenshots/Screenshot_$(date +%Y%m%d_%H%M%S).png\""])
            return
        }
        var cmds = {
            "lock": ["sh", "-c", "loginctl lock-session"],
            "suspend": ["systemctl", "suspend"],
            "logout": ["sh", "-c", "loginctl terminate-user \"$USER\""],
            "reboot": ["systemctl", "reboot"],
            "shutdown": ["systemctl", "poweroff"],
            "settings": ["sh", "-c", "qs ipc call applauncher close; qs ipc call settings open"],
            "theme": ["sh", "-c", "qs ipc call applauncher close; qs ipc call theme open"],
            "cc": ["sh", "-c", "qs ipc call applauncher close; qs ipc call controlcenter open"],
            "clear": ["sh", "-c", "qs ipc call notifications clear"]
        }
        if (cmds[a]) {
            if (a !== "clear")
                view.closeRequested()
            runCmd(cmds[a])
        }
    }

    function firstKeyword(app) {
        if (!app)
            return ""
        var k = app.keywords
        var arr = []
        if (typeof k === "string")
            arr = k.split(/[;,]/)
        else if (k && k.length)
            for (var i = 0; i < k.length; i++)
                arr.push(String(k[i]))
        for (var j = 0; j < arr.length; j++) {
            var v = arr[j].trim()
            if (v !== "")
                return v.length > 16 ? v.slice(0, 15) + "…" : v
        }
        return ""
    }

    readonly property var chips: {
        var app = currentApp
        if (!app)
            return []
        var out = []
        var opened = state.launchCount(app.id)
        var recent = state.recentIds.indexOf(app.id) !== -1
        out.push({
            "icon": "󰥔",
            "label": opened > 0
                ? ("Opened " + opened + (opened === 1 ? " time" : " times"))
                : (recent ? "Recent" : "App")
        })
        var kw = firstKeyword(app)
        if (kw !== "")
            out.push({ "icon": "󰀻", "label": kw })
        return out
    }

    function resetAndFocus() {
        searchInput.text = ""
        view.queryEdited("")
        view.mode = "apps"
        view.modeSelected = 0
        Qt.callLater(function() { searchInput.forceActiveFocus() })
    }

    Connections {
        target: view.state
        function onLauncherVisibleChanged() {
            if (view.state.launcherVisible)
                view.resetAndFocus()
        }
    }

    Process { id: execProc }

    Process {
        id: clipRead
        command: ["sh", "-c", "wl-paste --no-newline 2>/dev/null | head -c 300"]
        stdout: SplitParser {
            onRead: function(line) { view.clipText += line }
        }
    }

    // ── Sheet ─────────────────────────────────────────────────────────
    Rectangle {
        id: panel

        width: view.panelW
        height: view.panelH
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        color: view.panelBg
        topLeftRadius: 20
        topRightRadius: 20
        bottomLeftRadius: 0
        bottomRightRadius: 0

        Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        transform: Translate {
            y: view.state.launcherVisible ? 0 : view.panelH + 8
            Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        }

        // Nuốt click vào nền panel để không bị MouseArea ngoài đóng.
        MouseArea { anchors.fill: parent }

        Column {
            x: view.pad
            y: view.pad
            width: panel.width - view.pad * 2
            spacing: 0

            // ── Search pill ────────────────────────────────────────────
            Rectangle {
                id: searchBar
                width: parent.width
                height: view.searchH
                radius: height / 2
                color: view.searchBg

                // Chip trái: kính lúp (apps) hoặc icon mode (khi vào mode).
                Rectangle {
                    x: 5
                    width: view.modeActive ? 26 : 24
                    height: width
                    radius: view.modeActive ? 9 : 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: view.modeActive ? view.paleFill : view.searchChip

                    Text {
                        anchors.centerIn: parent
                        text: view.modeActive ? view.activeMode.icon : "󰍉"
                        color: view.modeActive ? view.paleInk : "#ffffff"
                        font.family: view.theme.fontFamily
                        font.pixelSize: view.modeActive ? 12 : 11
                    }
                }

                // Pill tên mode (chỉ khi đang ở mode).
                Rectangle {
                    id: modeLabel
                    visible: view.modeActive
                    x: 36
                    width: visible ? modeLabelText.implicitWidth + 18 : 0
                    height: 22
                    radius: 11
                    anchors.verticalCenter: parent.verticalCenter
                    color: view.paleFill

                    Text {
                        id: modeLabelText
                        anchors.centerIn: parent
                        text: view.activeMode.label
                        color: view.paleInk
                        font.family: view.theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                    }
                }

                // Badge số kết quả bên phải (chỉ khi đang ở mode).
                Rectangle {
                    id: countBadge
                    visible: view.modeActive
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: visible ? countText.implicitWidth + 16 : 0
                    height: 20
                    radius: 10
                    color: view.paleFill

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: view.modeCountText
                        color: view.paleInk
                        font.family: view.theme.fontFamily
                        font.pixelSize: 8
                        font.bold: true
                    }
                }

                // Placeholder + ô nhập.
                Item {
                    id: inputArea
                    anchors.left: view.modeActive ? modeLabel.right : searchBar.left
                    anchors.leftMargin: view.modeActive ? 8 : 36
                    anchors.right: view.modeActive ? countBadge.left : parent.right
                    anchors.rightMargin: view.modeActive ? 6 : 10
                    height: parent.height

                    Text {
                        anchors.fill: parent
                        text: view.placeholderText
                        color: view.theme.colFg
                        opacity: 0.50
                        font.family: view.theme.fontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        visible: searchInput.text === "" && searchInput.preeditText === ""
                    }

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        color: view.theme.colFg
                        selectionColor: view.theme.accent
                        selectedTextColor: view.theme.onAccent
                        font.family: view.theme.fontFamily
                        font.pixelSize: 12
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true

                        onTextChanged: {
                            view.queryEdited(text + preeditText)
                            view.modeSelected = 0
                        }
                        onPreeditTextChanged: view.queryEdited(text + preeditText)

                        Keys.onPressed: function(event) {
                            var k = event.key
                            if (k === Qt.Key_Up || k === Qt.Key_Down
                                    || k === Qt.Key_Left || k === Qt.Key_Right) {
                                view.handleArrow(k)
                                event.accepted = true
                            } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                                if (searchInput.preeditText !== "") {
                                    event.accepted = false
                                    return
                                }
                                view.activate()
                                event.accepted = true
                            } else if (k === Qt.Key_Escape) {
                                view.closeRequested()
                                event.accepted = true
                            } else if (k === Qt.Key_Backspace && view.modeActive
                                    && searchInput.text === "") {
                                view.setMode("apps")
                                event.accepted = true
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 8 }

            // ── Nội dung thay đổi theo mode ────────────────────────────
            Item {
                width: parent.width
                height: view.contentH

                // ══ MODE APPS: Most used + thẻ chi tiết ════════════════
                Item {
                    anchors.fill: parent
                    visible: !view.modeActive

                    Column {
                        width: view.leftW
                        spacing: 4

                        Item {
                            width: parent.width
                            height: 14

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: view.isSearching
                                    ? "Results (" + view.apps.length + ")"
                                    : "Most used"
                                color: view.theme.colFg
                                font.family: view.theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Ctrl+P pins the selected app"
                                color: view.theme.colMuted
                                font.family: view.theme.fontFamily
                                font.pixelSize: 7
                            }
                        }

                        Grid {
                            id: appGrid
                            width: parent.width
                            columns: 4
                            columnSpacing: 4
                            rowSpacing: 3

                            Repeater {
                                model: view.pageApps

                                delegate: Item {
                                    id: tile
                                    required property var modelData
                                    required property int index

                                    readonly property int globalIndex: view.page * view.maxTiles + index
                                    readonly property bool sel: view.selectedIndex === globalIndex

                                    width: (appGrid.width - 12) / 4
                                    height: 67

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 16
                                        color: tile.sel
                                            ? view.selFill
                                            : (tileMouse.containsMouse
                                                ? Qt.rgba(1, 1, 1, view.darkExp ? 0.06 : 0.05)
                                                : "transparent")

                                        Behavior on color { ColorAnimation { duration: 110 } }

                                        Column {
                                            width: parent.width
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.top: parent.top
                                            anchors.topMargin: 5
                                            spacing: 1

                                            Item {
                                                width: 32
                                                height: 32
                                                anchors.horizontalCenter: parent.horizontalCenter

                                                Image {
                                                    id: iconImg
                                                    anchors.centerIn: parent
                                                    width: 32
                                                    height: 32
                                                    source: (modelData.icon && modelData.icon !== "")
                                                        ? "image://icon/" + modelData.icon
                                                        : ""
                                                    sourceSize.width: 64
                                                    sourceSize.height: 64
                                                    smooth: true
                                                    mipmap: true
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: iconImg.status !== Image.Ready
                                                    text: (modelData.name || "?").charAt(0).toUpperCase()
                                                    color: tile.sel ? view.selInk : view.theme.colFg
                                                    font.family: view.theme.fontFamily
                                                    font.pixelSize: 15
                                                    font.bold: true
                                                }
                                            }

                                            Text {
                                                width: parent.width - 8
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: modelData.name || ""
                                                color: tile.sel ? view.selInk : view.theme.colFg
                                                opacity: tile.sel ? 0.92 : 0.88
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 8
                                                font.bold: tile.sel
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: view.hoverIndex(tile.globalIndex)
                                        onClicked: view.launchAt(tile.globalIndex)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: view.apps.length === 0
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: -95
                        text: view.isSearching ? "No apps found" : "No apps"
                        color: view.theme.colMuted
                        font.family: view.theme.fontFamily
                        font.pixelSize: 11
                    }

                    // Thẻ chi tiết app đang chọn
                    Rectangle {
                        id: detailCard
                        anchors.right: parent.right
                        width: view.detailW
                        height: parent.height
                        radius: 18
                        clip: true
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: view.detailA }
                            GradientStop { position: 1.0; color: view.detailB }
                        }

                        // Nút ghim góc phải trên như video.
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            width: 22
                            height: 22
                            radius: 11
                            color: Qt.rgba(1, 1, 1, 0.14)

                            Text {
                                anchors.centerIn: parent
                                text: "󰐃"
                                color: "#ffffff"
                                font.family: view.theme.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        Column {
                            visible: view.currentApp !== null
                            anchors.centerIn: parent
                            width: parent.width - 20
                            spacing: 0

                            Item {
                                width: 50
                                height: 50
                                anchors.horizontalCenter: parent.horizontalCenter

                                Image {
                                    id: bigIcon
                                    anchors.centerIn: parent
                                    width: 46
                                    height: 46
                                    source: (view.currentApp && view.currentApp.icon)
                                        ? "image://icon/" + view.currentApp.icon
                                        : ""
                                    sourceSize.width: 92
                                    sourceSize.height: 92
                                    smooth: true
                                    mipmap: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: bigIcon.status !== Image.Ready
                                    text: view.currentApp
                                        ? (view.currentApp.name || "?").charAt(0).toUpperCase()
                                        : ""
                                    color: "#ffffff"
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 20
                                    font.bold: true
                                }
                            }

                            Item { width: 1; height: 4 }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: view.currentApp ? (view.currentApp.name || "") : ""
                                color: "#ffffff"
                                font.family: view.theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }

                            Text {
                                visible: !!(view.currentApp && view.currentApp.genericName
                                    && view.currentApp.genericName !== "")
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: view.currentApp ? (view.currentApp.genericName || "") : ""
                                color: view.faintInk
                                font.family: view.theme.fontFamily
                                font.pixelSize: 8
                            }

                            Item {
                                width: 1
                                height: visible ? 3 : 0
                                visible: !!(view.currentApp && view.currentApp.comment
                                    && view.currentApp.comment !== "")
                            }

                            Text {
                                visible: !!(view.currentApp && view.currentApp.comment
                                    && view.currentApp.comment !== "")
                                width: parent.width - 4
                                anchors.horizontalCenter: parent.horizontalCenter
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                text: view.currentApp ? (view.currentApp.comment || "") : ""
                                color: view.softInk
                                font.family: view.theme.fontFamily
                                font.pixelSize: 8
                                lineHeight: 1.05
                            }

                            Item { width: 1; height: 7 }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 4

                                Repeater {
                                    model: view.chips

                                    delegate: Rectangle {
                                        id: chip
                                        required property var modelData
                                        width: chipRow.implicitWidth + 12
                                        height: 17
                                        radius: 8
                                        color: Qt.rgba(1, 1, 1, 0.14)

                                        Row {
                                            id: chipRow
                                            anchors.centerIn: parent
                                            spacing: 3

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: chip.modelData.icon
                                                color: view.softInk
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 7
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: chip.modelData.label
                                                color: view.softInk
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 7
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ══ MODE CONTENT ═══════════════════════════════════════
                Item {
                    anchors.fill: parent
                    visible: view.modeActive

                    // ── Calculator ─────────────────────────────────────
                    Item {
                        anchors.fill: parent
                        visible: view.mode === "calculator"

                        Column {
                            width: view.leftW
                            spacing: 0

                            Rectangle {
                                width: parent.width
                                height: 42
                                radius: 13
                                color: view.selFill

                                Rectangle {
                                    x: 7
                                    width: 26
                                    height: 26
                                    radius: 13
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: view.paleInk

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰥔"
                                        color: view.paleFill
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                }

                                Column {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 40
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 0

                                    Text {
                                        text: view.calcResult.ok ? view.calcResult.text : "—"
                                        color: view.selInk
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    Text {
                                        text: view.calcResult.expr !== ""
                                            ? view.calcResult.expr
                                            : "2^10 · 15% of 80 · 5 km to mi"
                                        color: view.selInk
                                        opacity: 0.62
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 7
                                    }
                                }

                                Row {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Copy"
                                        color: view.selInk
                                        opacity: 0.8
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 8
                                    }

                                    Rectangle {
                                        width: 18
                                        height: 18
                                        radius: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: view.paleInk

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰆏"
                                            color: view.paleFill
                                            font.family: view.theme.fontFamily
                                            font.pixelSize: 8
                                        }
                                    }
                                }
                            }

                            Item { width: 1; height: 52 }

                            Row {
                                width: parent.width
                                spacing: 8

                                Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: view.modeChipBg

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰃬"
                                        color: view.softInk
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                }

                                Column {
                                    width: parent.width - 34
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2

                                    Text {
                                        text: "Calculator"
                                        color: view.theme.colFg
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 9
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        wrapMode: Text.Wrap
                                        text: "Live result while you type, also unit conversions and the answer in hex / binary. Enter copies it."
                                        color: view.theme.colMuted
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 7
                                        lineHeight: 1.1
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            width: view.detailW
                            height: parent.height
                            radius: 18
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: view.detailA }
                                GradientStop { position: 1.0; color: view.detailB }
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: view.calcResult.ok ? view.calcResult.text : "—"
                                    color: "#ffffff"
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 30
                                    font.bold: true
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: view.calcResult.expr !== "" ? view.calcResult.expr : "2^10"
                                    color: view.faintInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 8
                                }
                            }
                        }
                    }

                    // ── Emoji ──────────────────────────────────────────
                    Item {
                        anchors.fill: parent
                        visible: view.mode === "emoji"

                        Item {
                            width: view.leftW
                            height: parent.height
                            clip: true

                            Grid {
                                x: 0
                                y: 1
                                columns: 10
                                columnSpacing: 3
                                rowSpacing: 2

                                Repeater {
                                    model: view.emojiFiltered.slice(0, 50)

                                    delegate: Rectangle {
                                        id: emojiCell
                                        required property var modelData
                                        required property int index

                                        readonly property bool sel: view.modeSelected === index

                                        width: 32
                                        height: 32
                                        radius: 12
                                        color: sel
                                            ? view.selFill
                                            : (emojiMouse.containsMouse
                                                ? Qt.rgba(1, 1, 1, 0.06)
                                                : "transparent")

                                        Text {
                                            anchors.centerIn: parent
                                            text: emojiCell.modelData.e
                                            font.pixelSize: 17
                                        }

                                        MouseArea {
                                            id: emojiMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: view.modeSelected = emojiCell.index
                                            onClicked: {
                                                if (view.modeSelected === emojiCell.index)
                                                    view.activate()
                                                else
                                                    view.modeSelected = emojiCell.index
                                            }
                                        }
                                    }
                                }
                            }

                            // Scrollbar mảnh bên phải lưới emoji (như video).
                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                y: 3
                                width: 3
                                height: parent.height - 6
                                radius: 1.5
                                color: Qt.rgba(1, 1, 1, 0.16)
                            }

                            Text {
                                visible: view.emojiFiltered.length === 0
                                anchors.centerIn: parent
                                text: "No emoji found"
                                color: view.theme.colMuted
                                font.family: view.theme.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            width: view.detailW
                            height: parent.height
                            radius: 18
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: view.detailA }
                                GradientStop { position: 1.0; color: view.detailB }
                            }

                            Column {
                                visible: view.currentEmoji !== null
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: view.currentEmoji ? view.currentEmoji.e : ""
                                    font.pixelSize: 46
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: view.currentEmoji ? view.currentEmoji.n : ""
                                    color: "#ffffff"
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                        }
                    }

                    // ── Các mode dạng danh sách ────────────────────────
                    Item {
                        anchors.fill: parent
                        visible: view.isListMode

                        Item {
                            width: view.leftW
                            height: parent.height
                            clip: true

                            Column {
                                width: parent.width
                                spacing: 2

                                Repeater {
                                    model: view.modeItems.slice(0, view.mode === "files" ? 7 : 6)

                                    delegate: Rectangle {
                                        id: listRow
                                        required property var modelData
                                        required property int index

                                        readonly property bool sel: view.modeSelected === index

                                        width: view.leftW
                                        height: 38
                                        radius: 12
                                        color: sel
                                            ? view.selFill
                                            : (rowMouse.containsMouse
                                                ? Qt.rgba(1, 1, 1, 0.05)
                                                : "transparent")

                                        // Ô icon: mode Files có thumbnail gradient kiểu video.
                                        Rectangle {
                                            x: 6
                                            width: 24
                                            height: 24
                                            radius: 7
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: listRow.modelData.action === "file"
                                                ? "#f4f1ea"
                                                : (listRow.sel ? view.paleInk : view.rowIconBg)

                                            Rectangle {
                                                visible: listRow.modelData.action === "file"
                                                anchors.centerIn: parent
                                                width: parent.width - 6
                                                height: parent.height - 6
                                                radius: 3
                                                border.width: 1
                                                border.color: "#ffffff"
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal
                                                    GradientStop { position: 0.0; color: "#f5c94a" }
                                                    GradientStop { position: 0.42; color: "#e64a3a" }
                                                    GradientStop { position: 1.0; color: "#8f3fb3" }
                                                }
                                            }

                                            Text {
                                                visible: listRow.modelData.action !== "file"
                                                anchors.centerIn: parent
                                                text: listRow.modelData.icon || "󰈙"
                                                color: listRow.sel ? view.paleFill : view.rowIconInk
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 10
                                            }
                                        }

                                        Column {
                                            x: 38
                                            width: parent.width - 38 - 62
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 1

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: listRow.modelData.title || ""
                                                color: listRow.sel ? view.selInk : view.theme.colFg
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 9
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: listRow.modelData.sub || ""
                                                color: listRow.sel ? view.selInk : view.theme.colMuted
                                                opacity: listRow.sel ? 0.66 : 1
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 7
                                            }
                                        }

                                        Row {
                                            visible: listRow.sel
                                            anchors.right: parent.right
                                            anchors.rightMargin: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 5

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: listRow.modelData.right || "Open"
                                                color: view.selInk
                                                opacity: 0.80
                                                font.family: view.theme.fontFamily
                                                font.pixelSize: 8
                                            }

                                            Rectangle {
                                                width: 18
                                                height: 18
                                                radius: 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: view.paleInk

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "↵"
                                                    color: view.paleFill
                                                    font.family: view.theme.fontFamily
                                                    font.pixelSize: 8
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: rowMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: view.modeSelected = listRow.index
                                            onClicked: {
                                                if (view.modeSelected === listRow.index)
                                                    view.activate()
                                                else
                                                    view.modeSelected = listRow.index
                                            }
                                        }
                                    }
                                }
                            }

                            // Scrollbar mảnh bên phải danh sách (như video).
                            Rectangle {
                                visible: view.modeItems.length > 0
                                anchors.right: parent.right
                                anchors.rightMargin: 2
                                y: 3
                                width: 3
                                height: visible
                                    ? Math.min(parent.height - 6,
                                        Math.max(36, parent.height * 0.78))
                                    : 0
                                radius: 1.5
                                color: Qt.rgba(1, 1, 1, view.mode === "files" ? 0.30 : 0.16)
                            }

                            Text {
                                visible: view.modeItems.length === 0
                                anchors.centerIn: parent
                                text: "No results"
                                color: view.theme.colMuted
                                font.family: view.theme.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        Rectangle {
                            anchors.right: parent.right
                            width: view.detailW
                            height: parent.height
                            radius: 18
                            clip: true
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: view.detailA }
                                GradientStop { position: 1.0; color: view.detailB }
                            }

                            // Preview nhỏ cho mode Windows (giống ảnh thu nhỏ trong video).
                            Rectangle {
                                visible: view.mode === "windows" && view.currentModeItem !== null
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 10
                                width: parent.width - 24
                                height: 82
                                radius: 9
                                clip: true
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "#1b2230" }
                                    GradientStop { position: 1.0; color: "#0d1119" }
                                }
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.12)

                                Rectangle {
                                    x: 8; y: 7
                                    width: parent.width - 16; height: 11; radius: 5
                                    color: "#242c3e"
                                    Row {
                                        anchors.left: parent.left; anchors.leftMargin: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2
                                        Repeater {
                                            model: ["#e06c75", "#e5c07b", "#98c379"]
                                            Rectangle {
                                                required property var modelData
                                                width: 4; height: 4; radius: 2; color: modelData
                                            }
                                        }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 44; height: 3; radius: 1.5
                                        color: Qt.rgba(1, 1, 1, 0.18)
                                    }
                                }

                                Column {
                                    x: 9; y: 25; spacing: 4
                                    Repeater {
                                        model: [22, 16, 20, 13, 18]
                                        Rectangle {
                                            required property var modelData
                                            width: modelData; height: 3; radius: 1.5
                                            color: Qt.rgba(1, 1, 1, 0.22)
                                        }
                                    }
                                }

                                Column {
                                    x: 48; y: 24; spacing: 3
                                    Repeater {
                                        model: [58, 44, 52, 38, 50, 34]
                                        Rectangle {
                                            required property var modelData
                                            required property int index
                                            width: modelData
                                            height: 3; radius: 1.5
                                            color: index === 1 ? "#a78bfa" : Qt.rgba(1, 1, 1, 0.16)
                                        }
                                    }
                                }

                                Rectangle {
                                    x: parent.width - 54; y: 24
                                    width: 44; height: 30; radius: 5
                                    color: "#6d3bb8"
                                    Rectangle {
                                        anchors.left: parent.left; anchors.leftMargin: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 15; height: 15; radius: 7.5; color: "#e879f9"
                                    }
                                    Rectangle {
                                        x: 25; anchors.verticalCenter: parent.verticalCenter
                                        width: 14; height: 3; radius: 1.5
                                        color: Qt.rgba(1, 1, 1, 0.75)
                                    }
                                }

                                Rectangle {
                                    x: 8; y: parent.height - 22
                                    width: 46; height: 14; radius: 4
                                    color: "#242c3e"
                                    Rectangle {
                                        anchors.left: parent.left; anchors.leftMargin: 4
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 22; height: 3; radius: 1.5
                                        color: Qt.rgba(1, 1, 1, 0.22)
                                    }
                                }
                            }

                            Column {
                                visible: view.currentModeItem !== null
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: view.mode === "windows" ? 50 : 0
                                width: parent.width - 20
                                spacing: 5

                                // Mode Files: blob pale chứa thumbnail gradient như video.
                                Item {
                                    visible: view.mode === "files"
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 58
                                    height: 58

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 19
                                        color: view.paleFill
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 27
                                        height: 25
                                        radius: 4
                                        border.width: 2
                                        border.color: "#ffffff"
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#f5c94a" }
                                            GradientStop { position: 0.42; color: "#e64a3a" }
                                            GradientStop { position: 1.0; color: "#8f3fb3" }
                                        }
                                    }
                                }

                                // Các mode khác: chip tròn pale + icon.
                                Rectangle {
                                    visible: view.mode !== "windows" && view.mode !== "files"
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 46
                                    height: 46
                                    radius: 23
                                    color: view.paleFill

                                    Text {
                                        anchors.centerIn: parent
                                        text: view.currentModeItem ? (view.currentModeItem.icon || "󰈙") : ""
                                        color: view.paleInk
                                        font.family: view.theme.fontFamily
                                        font.pixelSize: 21
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: view.mode === "windows" ? Text.Wrap : Text.NoWrap
                                    maximumLineCount: view.mode === "windows" ? 2 : 1
                                    elide: Text.ElideRight
                                    text: view.currentModeItem ? (view.currentModeItem.title || "") : ""
                                    color: "#ffffff"
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: view.mode === "files" || view.mode === "windows" ? 12 : 13
                                    font.bold: true
                                }

                                // Files: đường dẫn + trạng thái canh trái trong khối giữa thẻ.
                                Column {
                                    visible: view.mode === "files" && view.currentModeItem !== null
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: parent.width - 2
                                    spacing: 6
                                    topPadding: 2

                                    Item {
                                        width: parent.width
                                        height: 12

                                        Text {
                                            id: folderIco
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "󰉋"
                                            color: view.softInk
                                            font.family: view.theme.fontFamily
                                            font.pixelSize: 9
                                        }

                                        Text {
                                            anchors.left: folderIco.right
                                            anchors.leftMargin: 5
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            elide: Text.ElideRight
                                            text: view.currentModeItem ? (view.currentModeItem.path || "") : ""
                                            color: view.softInk
                                            font.family: view.theme.fontFamily
                                            font.pixelSize: 9
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: statusText.implicitHeight + 2

                                        Text {
                                            id: clockIco
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.topMargin: 2
                                            text: "󰥔"
                                            color: view.faintInk
                                            font.family: view.theme.fontFamily
                                            font.pixelSize: 9
                                        }

                                        Text {
                                            id: statusText
                                            anchors.left: clockIco.right
                                            anchors.leftMargin: 5
                                            anchors.right: parent.right
                                            wrapMode: Text.Wrap
                                            text: view.currentModeItem ? (view.currentModeItem.status || "") : ""
                                            color: view.faintInk
                                            font.family: view.theme.fontFamily
                                            font.pixelSize: 7
                                            lineHeight: 1.05
                                        }
                                    }
                                }

                                // Windows: chỉ subtitle như video.
                                Text {
                                    visible: view.mode === "windows"
                                        && !!(view.currentModeItem && view.currentModeItem.sub)
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: view.currentModeItem ? (view.currentModeItem.sub || "") : ""
                                    color: view.faintInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 8
                                }

                                // Các mode còn lại: sub + path + status căn giữa.
                                Text {
                                    visible: view.mode !== "files" && view.mode !== "windows"
                                        && !!(view.currentModeItem && view.currentModeItem.sub)
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    text: view.currentModeItem ? (view.currentModeItem.sub || "") : ""
                                    color: view.faintInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 8
                                    lineHeight: 1.05
                                }

                                Text {
                                    visible: view.mode !== "files" && view.mode !== "windows"
                                        && !!(view.currentModeItem && view.currentModeItem.path)
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: view.currentModeItem && view.currentModeItem.path
                                        ? ("󰉋  " + view.currentModeItem.path) : ""
                                    color: view.softInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 8
                                }

                                Text {
                                    visible: view.mode !== "files" && view.mode !== "windows"
                                        && !!(view.currentModeItem && view.currentModeItem.status)
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    text: view.currentModeItem ? ("󰥔  " + view.currentModeItem.status) : ""
                                    color: view.faintInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 7
                                    lineHeight: 1.05
                                }
                            }
                        }
                    }
                }
            }

            // ── Khoảng cách + thanh mode (chỉ ở màn apps) ──────────────
            Item { width: 1; height: 8 }

            Item {
                id: modeBar
                width: parent.width
                height: view.modeActive ? 0 : view.modeBarH
                visible: !view.modeActive

                Grid {
                    width: parent.width
                    columns: 5
                    columnSpacing: 6
                    rowSpacing: 5

                    Repeater {
                        model: view.modes

                        delegate: Rectangle {
                            id: modeChip
                            required property var modelData

                            width: (modeBar.width - 24) / 5
                            height: 30
                            radius: 10
                            color: modeMouse.containsMouse
                                ? (view.darkExp ? "#464a64" : view.theme.colHover)
                                : view.modeChipBg
                            border.width: 1
                            border.color: view.modeChipBorder

                            Rectangle {
                                x: 4
                                width: 22
                                height: 22
                                radius: 8
                                anchors.verticalCenter: parent.verticalCenter
                                color: view.rowIconBg

                                Text {
                                    anchors.centerIn: parent
                                    text: modeChip.modelData.icon
                                    color: view.rowIconInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 31
                                anchors.right: keyCap.left
                                anchors.rightMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: modeChip.modelData.label
                                color: view.theme.colFg
                                font.family: view.theme.fontFamily
                                font.pixelSize: 8
                                font.bold: true
                            }

                            Rectangle {
                                id: keyCap
                                anchors.right: parent.right
                                anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: modeKey.implicitWidth + 7
                                height: 15
                                radius: 4
                                color: view.darkExp ? "#232633" : view.theme.colWell

                                Text {
                                    id: modeKey
                                    anchors.centerIn: parent
                                    text: modeChip.modelData.key
                                    color: view.keycapInk
                                    opacity: 0.82
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 7
                                }
                            }

                            MouseArea {
                                id: modeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: view.setMode(modeChip.modelData.id)
                            }
                        }
                    }
                }
            }

            Item {
                width: 1
                height: view.modeActive ? 0 : 6
            }

            Item { width: 1; height: 8 }

            // ── Key hints (đổi theo mode) ──────────────────────────────
            Item {
                width: parent.width
                height: view.hintH

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7

                    Repeater {
                        model: view.hints

                        delegate: Row {
                            required property var modelData
                            spacing: 3
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: keyLabel.implicitWidth + 8
                                height: 15
                                radius: 5
                                anchors.verticalCenter: parent.verticalCenter
                                color: view.keycapBg

                                Text {
                                    id: keyLabel
                                    anchors.centerIn: parent
                                    text: modelData[0]
                                    color: view.keycapInk
                                    font.family: view.theme.fontFamily
                                    font.pixelSize: 7
                                    font.bold: true
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData[1]
                                color: view.theme.colMuted
                                font.family: view.theme.fontFamily
                                font.pixelSize: 7
                            }
                        }
                    }
                }
            }
        }
    }
}
