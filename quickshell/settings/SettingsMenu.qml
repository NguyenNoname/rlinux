import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "../shared"
import "../theme"

// Menu Cài đặt riêng, bố cục học theo Settings của DarkShadowShell:
// rail icon bên trái + header lớn (back, tiêu đề, ô tìm kiếm) + các trang
// Giao diện / Thông báo / Hệ thống / Giới thiệu (hero + lưới thông tin máy).
// Chức năng cũ giữ nguyên: style, nền bar, màu/theme, hình nền, ngôn ngữ,
// DND + xoá thông báo, nút nguồn.
PanelWindow {
    id: root

    required property var theme
    property var controlCenter: null
    property var themeMenu: null
    property var wallpaperPicker: null
    property var notifManager: null

    property bool isOpen: false
    property bool busy: false
    property string errorText: ""

    property string page: "appearance"
    property var pageStack: []
    property string searchQuery: ""
    property bool searchFocused: false

    property bool aboutLoading: false
    property int barSizeTarget: -1
    readonly property int barSizeShown: root.barSizeTarget >= 0
        ? root.barSizeTarget : root.theme.barH
    property var aboutData: ({
        "os": "", "kernel": "", "desktop": "", "display": "",
        "cpu": "", "memory": "", "gpu": "", "uptime": ""
    })

    readonly property string scriptPath: Quickshell.shellDir + "/scripts/bar-theme.py"
    readonly property string aboutScriptPath: Quickshell.shellDir + "/scripts/cc-settings-about.sh"

    // Panel rộng hơn bản cũ để đủ chỗ cho rail trái + lưới 2 cột kiểu ảnh.
    readonly property int panelW: Math.min(680, (screen ? screen.width : 1920) - 48)
    readonly property int panelH: Math.max(480, Math.min(650, (screen ? screen.height : 1080) - theme.barH - 40))
    readonly property bool exp: theme.expressiveStyle

    // Token màu bám theme hiện tại (không hardcode xanh của tác giả).
    readonly property color cardBg: root.theme.colSoft
    readonly property color chipBg: root.theme.colRaised
    readonly property color railBg: root.theme.mixColor(root.theme.colBg,
        Qt.rgba(0, 0, 0, 1), root.theme.expressiveDark ? 0.22 : 0.06)
    readonly property color heroTop: root.theme.mixColor(root.theme.colSoft, root.theme.accent, 0.22)
    readonly property color heroBottom: root.theme.colSoft

    readonly property string themeLabel: {
        if (root.theme.mode === "wallpaper")
            return root.theme.tr("wallpaperAccent")
        if (root.theme.mode === "custom")
            return root.theme.tr("customAccent")
        if (root.theme.catppuccinActive && root.theme.activeFlavor)
            return "Catppuccin " + root.theme.activeFlavor.name
        return "Gruvbox"
    }

    readonly property string accentHex: String(root.theme.accent).toUpperCase()

    readonly property string wallpaperName: {
        var path = root.theme.wallpaper
        if (path === "")
            return root.theme.tr("noWallpaper")
        var parts = path.split("/")
        return parts[parts.length - 1]
    }

    readonly property string barPresetLabel: root.theme.barPresetMode === "island"
        ? "Island"
        : (root.theme.barPresetMode === "utility"
            ? "Utility"
            : (root.theme.barPresetMode === "style4"
                ? "Style 4"
                : root.t("Bar cũ", "Original")))
    readonly property string summary: root.themeLabel + " · " + root.accentHex
        + " · " + root.barPresetLabel

    readonly property string confirmPower: root.controlCenter
        ? root.controlCenter.confirmPowerAction
        : ""

    function t(vi, en) {
        return root.theme.language === "vi" ? vi : en
    }

    readonly property var navPages: [
        { "key": "appearance", "icon": "󰏘", "vi": "Giao diện", "en": "Appearance" },
        { "key": "barstyle", "icon": "󰍹", "vi": "Kiểu bar", "en": "Bar style" },
        { "key": "notifications", "icon": "󰂚", "vi": "Thông báo", "en": "Notifications" },
        { "key": "system", "icon": "󰐥", "vi": "Hệ thống", "en": "System" },
        { "key": "about", "icon": "󰋼", "vi": "Giới thiệu", "en": "About" }
    ]

    function pageTitle(key) {
        switch (key) {
        case "barstyle":
            return root.t("Kiểu bar", "Bar style")
        case "notifications":
            return root.t("Thông báo", "Notifications")
        case "system":
            return root.t("Hệ thống", "System")
        case "about":
            return root.t("Giới thiệu", "About")
        default:
            return root.t("Giao diện", "Appearance")
        }
    }

    function norm(s) {
        return String(s).toLowerCase()
            .replace(/[àáạảãâầấậẩẫăằắặẳẵ]/g, "a")
            .replace(/[èéẹẻẽêềếệểễ]/g, "e")
            .replace(/[ìíịỉĩ]/g, "i")
            .replace(/[òóọỏõôồốộổỗơờớợởỡ]/g, "o")
            .replace(/[ùúụủũưừứựửữ]/g, "u")
            .replace(/[ỳýỵỷỹ]/g, "y")
            .replace(/đ/g, "d")
    }

    readonly property var searchItems: [
        { "id": "page:appearance", "icon": "󰏘",
          "title": root.t("Giao diện", "Appearance"),
          "sub": root.t("Phong cách, nền bar, màu sắc, hình nền, ngôn ngữ",
              "Style, bar background, colors, wallpaper, language") },
        { "id": "page:barstyle", "icon": "󰍹",
          "title": root.t("Kiểu bar", "Bar style"),
          "sub": root.t("Mẫu thanh bar", "Bar presets") },
        { "id": "page:notifications", "icon": "󰂚",
          "title": root.t("Thông báo", "Notifications"),
          "sub": root.t("Không làm phiền, xoá thông báo",
              "Do not disturb, clear notifications") },
        { "id": "page:system", "icon": "󰐥",
          "title": root.t("Hệ thống", "System"),
          "sub": root.t("Khoá, ngủ, đăng xuất, khởi động lại, tắt máy",
              "Lock, suspend, log out, reboot, shut down") },
        { "id": "page:about", "icon": "󰋼",
          "title": root.t("Giới thiệu", "About"),
          "sub": root.t("Thông tin máy và phiên bản", "System information and version") },
        { "id": "act:theme", "icon": "󰏘",
          "title": root.t("Màu sắc & theme", "Colors & themes"),
          "sub": root.t("Đổi theme và màu accent", "Change theme and accent color") },
        { "id": "act:wallpaper", "icon": "󰸉",
          "title": root.t("Hình nền", "Wallpaper"),
          "sub": root.t("Chọn hình nền", "Choose wallpaper") },
        { "id": "act:bar-old", "icon": "󰍹",
          "title": root.t("Bar cũ", "Original bar"),
          "sub": root.t("Launcher · giờ, workspace · cava · chuông",
              "Launcher · clock, workspaces · cava · bell") },
        { "id": "act:bar-island", "icon": "󰍹",
          "title": root.t("Bar Island", "Island bar"),
          "sub": root.t("Đảo gọn · giờ, workspace, status", "Compact island · clock, workspaces, status") },
        { "id": "act:bar-utility", "icon": "󰍹",
          "title": root.t("Bar Utility", "Utility bar"),
          "sub": root.t("Full-width · workspace, giờ, cava, thời tiết, stats", "Full-width · workspaces, clock, cava, weather, stats") },
        { "id": "act:bar-style4", "icon": "󰍹",
          "title": root.t("Bar Style 4", "Style 4 bar"),
          "sub": root.t("Thanh mảnh · media, stats, giờ, ngày, thời tiết, status", "Slim bar · media, stats, clock, date, weather, status") },
        { "id": "act:barbg-default", "icon": "󰌽",
          "title": root.t("Nền bar đen mặc định", "Default black bar"),
          "sub": "#000000" },
        { "id": "act:barbg-theme", "icon": "󰌽",
          "title": root.t("Nền bar theo theme", "Theme bar background"),
          "sub": root.t("Đen theo base của theme", "Base color of the theme") },
        { "id": "act:lang-vi", "icon": "󰗊",
          "title": "Tiếng Việt",
          "sub": root.t("Ngôn ngữ giao diện", "Interface language") },
        { "id": "act:lang-en", "icon": "󰗊",
          "title": "English",
          "sub": root.t("Ngôn ngữ giao diện", "Interface language") },
        { "id": "act:dnd", "icon": "󰂛",
          "title": root.t("Không làm phiền", "Do not disturb"),
          "sub": root.t("Bật / tắt DND", "Toggle DND") },
        { "id": "act:clear-notifs", "icon": "󰂛",
          "title": root.t("Xoá thông báo", "Clear notifications"),
          "sub": root.t("Xoá tất cả thông báo hiện tại", "Clear all current notifications") },
        { "id": "act:lock", "icon": "",
          "title": root.t("Khoá màn hình", "Lock"), "sub": root.t("Nguồn", "Power") },
        { "id": "act:suspend", "icon": "",
          "title": root.t("Ngủ", "Suspend"), "sub": root.t("Nguồn", "Power") },
        { "id": "act:logout", "icon": "󰍃",
          "title": root.t("Đăng xuất", "Log out"), "sub": root.t("Nguồn", "Power") },
        { "id": "act:reboot", "icon": "󰜉",
          "title": root.t("Khởi động lại", "Reboot"), "sub": root.t("Nguồn", "Power") },
        { "id": "act:shutdown", "icon": "󰐥",
          "title": root.t("Tắt máy", "Shut down"), "sub": root.t("Nguồn", "Power") }
    ]

    readonly property var searchResults: {
        var q = root.norm(root.searchQuery.trim())
        if (q === "")
            return []
        var out = []
        for (var i = 0; i < root.searchItems.length; i++) {
            var item = root.searchItems[i]
            if (root.norm(item.title).indexOf(q) !== -1
                    || root.norm(item.sub).indexOf(q) !== -1)
                out.push(item)
        }
        return out
    }

    readonly property var aboutCards: [
        { "icon": "󰌽", "label": root.t("Hệ điều hành", "System"),
          "value": root.aboutData.os !== "" ? root.aboutData.os : "…" },
        { "icon": "󰖲", "label": "Desktop",
          "value": root.aboutData.desktop !== "" ? root.aboutData.desktop : "…" },
        { "icon": "󰟀", "label": "Kernel",
          "value": root.aboutData.kernel !== "" ? root.aboutData.kernel : "…" },
        { "icon": "󰍹", "label": root.t("Màn hình", "Display"),
          "value": root.aboutData.display !== "" ? root.aboutData.display : "…" },
        { "icon": "󰻠", "label": "CPU",
          "value": root.aboutData.cpu !== "" ? root.aboutData.cpu : "…" },
        { "icon": "󰍛", "label": "RAM",
          "value": root.aboutData.memory !== "" ? root.aboutData.memory : "…" },
        { "icon": "󰢮", "label": "GPU",
          "value": root.aboutData.gpu !== "" ? root.aboutData.gpu : "…" },
        { "icon": "󱑎", "label": root.t("Hoạt động", "Uptime"),
          "value": root.aboutData.uptime !== "" ? root.aboutData.uptime : "…" }
    ]

    function open() {
        if (controlCenter)
            controlCenter.close()
        if (themeMenu)
            themeMenu.close()
        errorText = ""
        searchQuery = ""
        searchInput.text = ""
        pageStack = []
        isOpen = true
        contentFlick.contentY = 0
        if (page === "about")
            refreshAbout()
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    }

    function close() {
        isOpen = false
        searchQuery = ""
        searchInput.text = ""
    }

    function toggle() {
        if (isOpen)
            close()
        else
            open()
    }

    function setPage(key) {
        if (root.page === key)
            return
        root.page = key
        root.searchQuery = ""
        searchInput.text = ""
        contentFlick.contentY = 0
        if (key === "about")
            refreshAbout()
    }

    function navigate(key) {
        if (root.page === key) {
            contentFlick.contentY = 0
            return
        }
        var stack = root.pageStack.slice()
        stack.push(root.page)
        root.pageStack = stack
        setPage(key)
    }

    function back() {
        if (root.searchQuery !== "") {
            root.searchQuery = ""
            searchInput.text = ""
            return
        }
        var stack = root.pageStack.slice()
        if (stack.length > 0) {
            var prev = stack.pop()
            root.pageStack = stack
            setPage(prev)
        } else {
            root.close()
        }
    }

    function selectSearchResult(id) {
        root.searchQuery = ""
        searchInput.text = ""
        if (id.indexOf("page:") === 0) {
            navigate(id.substring(5))
            return
        }
        var act = id.substring(4)
        if (act === "theme") {
            openThemeMenu()
        } else if (act === "wallpaper") {
            openWallpaperPicker()
        } else if (act === "bar-old") {
            setBarPreset("old")
        } else if (act === "bar-island") {
            setBarPreset("island")
        } else if (act === "bar-utility") {
            setBarPreset("utility")
        } else if (act === "bar-style4") {
            setBarPreset("style4")
        } else if (act === "barbg-default") {
            setBarBg("default")
        } else if (act === "barbg-theme") {
            setBarBg("theme")
        } else if (act === "lang-vi") {
            setLanguage("vi")
        } else if (act === "lang-en") {
            setLanguage("en")
        } else if (act === "dnd") {
            if (notifManager)
                notifManager.dndOn = !notifManager.dndOn
        } else if (act === "clear-notifs") {
            if (notifManager)
                notifManager.clearAll()
        } else {
            triggerPower(act)
        }
    }

    function handleAboutLine(line) {
        var idx = line.indexOf("|")
        if (idx <= 0)
            return
        var key = line.slice(0, idx)
        var value = line.slice(idx + 1).trim()
        var data = {}
        for (var k in root.aboutData)
            data[k] = root.aboutData[k]
        data[key] = value
        root.aboutData = data
    }

    function refreshAbout() {
        if (aboutProc.running)
            return
        aboutLoading = true
        aboutProc.running = true
    }

    function openUrl(url) {
        if (urlProc.running)
            return
        urlProc.command = ["xdg-open", url]
        urlProc.running = true
    }

    function runCtl(args) {
        if (ctl.running)
            return
        errorText = ""
        busy = true
        ctl.exec(["python3", scriptPath].concat(args))
    }

    function setBarBg(mode) {
        if (busy || (mode !== "default" && mode !== "theme"))
            return
        if (root.theme.barBgMode === mode)
            return
        runCtl(["set-bar-bg", mode])
    }

    function setBarPreset(preset) {
        if (busy || (preset !== "old" && preset !== "island"
                && preset !== "utility" && preset !== "style4"))
            return
        if (root.theme.barPresetMode === preset)
            return
        runCtl(["set-bar-preset", preset])
    }

    function setBarHeight(px) {
        var v = Math.round(Number(px))
        if (isNaN(v))
            return
        v = Math.max(22, Math.min(64, v))
        if (v === root.barSizeShown)
            return
        root.barSizeTarget = v
        root.applyBarHeightSetting()
    }

    function applyBarHeightSetting() {
        if (root.barSizeTarget < 0 || ctl.running)
            return
        runCtl(["set-bar-height", String(root.barSizeTarget)])
    }

    function setStyle4Frame(mode) {
        if (busy || (mode !== "on" && mode !== "off"))
            return
        if ((mode === "on") === root.theme.style4FrameOn)
            return
        runCtl(["set-style4-frame", mode])
    }

    function setStyle4Icons(px) {
        var v = Math.round(Number(px))
        if (busy || isNaN(v))
            return
        v = Math.max(12, Math.min(22, v))
        if (v === root.theme.style4IconSize)
            return
        runCtl(["set-style4-icons", String(v)])
    }

    function setStyle4Workspace(mode) {
        if (busy || (mode !== "knob" && mode !== "button"))
            return
        if (mode === root.theme.style4WorkspaceMode)
            return
        runCtl(["set-style4-workspace", mode])
    }

    function setLanguage(code) {
        root.theme.setLanguage(code)
    }

    function toggleLanguage() {
        root.theme.setLanguage(root.theme.language === "vi" ? "en" : "vi")
    }

    function openThemeMenu() {
        close()
        if (themeMenu)
            themeMenu.open()
    }

    function openWallpaperPicker() {
        close()
        if (wallpaperPicker)
            wallpaperPicker.open()
    }

    function triggerPower(mode) {
        if (!controlCenter) {
            if (mode !== "reboot" && mode !== "shutdown")
                close()
            return
        }
        // Lần đầu bấm Khởi động lại / Tắt máy thì giữ menu mở để thấy trạng thái chờ xác nhận.
        var needsConfirm = (mode === "reboot" || mode === "shutdown")
            && controlCenter.confirmPowerAction !== mode
        if (!needsConfirm)
            close()
        controlCenter.triggerPower(mode)
    }

    visible: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-settings-menu"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusiveZone: -1
    color: "transparent"

    mask: Region {
        item: (root.isOpen || reveal.height > 1) ? backdrop : emptyMask
    }

    Item {
        id: emptyMask
        width: 0
        height: 0
    }

    IpcHandler {
        target: "settings"

        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function openPage(page: string): void { root.setPage(page); root.open() }
        function close(): void { root.close() }
        function setLanguage(code: string): void { root.setLanguage(code) }
        function toggleLanguage(): void { root.toggleLanguage() }
        function setBarPreset(preset: string): void { root.setBarPreset(preset) }
        function setBarBg(mode: string): void { root.setBarBg(mode) }
        function setBarHeight(px: string): void { root.setBarHeight(parseInt(px)) }
        function setStyle4Frame(mode: string): void { root.setStyle4Frame(mode) }
        function setStyle4Icons(px: string): void { root.setStyle4Icons(parseInt(px)) }
        function setStyle4Workspace(mode: string): void { root.setStyle4Workspace(mode) }
    }

    Process {
        id: ctl

        stderr: SplitParser {
            onRead: function(line) {
                var message = line.trim()
                if (message !== "")
                    root.errorText = message
            }
        }

        onExited: function(exitCode, exitStatus) {
            root.busy = false
            root.theme.reloadState()
            if (exitCode !== 0 && root.errorText === "")
                root.errorText = root.theme.tr("themeLoadError")
            if (root.barSizeTarget >= 0) {
                if (root.barSizeTarget === root.theme.barH)
                    root.barSizeTarget = -1
                else
                    root.applyBarHeightSetting()
            }
        }
    }

    Process {
        id: aboutProc
        running: false
        command: ["bash", root.aboutScriptPath]

        stdout: SplitParser {
            onRead: function(line) {
                root.handleAboutLine(line)
            }
        }

        onExited: function(exitCode, exitStatus) {
            root.aboutLoading = false
        }
    }

    Process {
        id: urlProc
        running: false
    }

    // Nuốt phím Esc khi menu mở.
    Item {
        id: keyCatcher
        width: 0
        height: 0
        focus: true
        Keys.onEscapePressed: root.close()
    }

    Item {
        id: backdrop
        anchors.fill: parent
        opacity: root.isOpen ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 160 } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.28)
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // Khung trồi xuống dưới bar, cùng nhịp với ThemeMenu / Control Center.
    Item {
        id: reveal
        width: root.panelW
        height: root.isOpen ? card.height : 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.theme.barH + 8
        clip: true
        opacity: root.isOpen ? 1 : 0

        Behavior on height {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutQuint
            }
        }

        Behavior on opacity { NumberAnimation { duration: 150 } }

        Rectangle {
            id: card
            width: parent.width
            // Co theo nội dung trang (tối thiểu 340 để rail không chồng nút đóng,
            // tối đa panelH); reveal.height lo phần animation mượt.
            height: Math.max(390, Math.min(root.panelH, 122 + pageColumn.implicitHeight))
            radius: 30
            color: root.theme.colBg
            border.width: root.exp ? 0 : 1
            border.color: root.theme.colBorder
            clip: true
            y: root.isOpen ? 0 : 12

            Behavior on y {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutQuint
                }
            }

            MouseArea {
                anchors.fill: parent
            }

            // ── Rail trái ──────────────────────────────────────────────
            Rectangle {
                id: rail
                z: 4
                width: 68
                height: parent.height
                color: root.railBg

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: root.theme.colBorder
                    opacity: 0.45
                }

                Column {
                    anchors.top: parent.top
                    anchors.topMargin: 18
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8

                    // Logo vuông bo tròn giống nút đầu rail của DarkShadowShell.
                    Rectangle {
                        width: 40
                        height: 40
                        radius: 20
                        color: root.theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            color: root.theme.onAccent
                            font.family: root.theme.fontFamily
                            font.pixelSize: 19
                        }
                    }

                    Item {
                        width: 1
                        height: 4
                    }

                    Repeater {
                        model: root.navPages

                        delegate: Item {
                            id: navItem
                            required property var modelData

                            readonly property bool active: root.page === modelData.key
                            readonly property bool hovered: navMouse.containsMouse

                            width: 52
                            height: 44

                            Rectangle {
                                anchors.centerIn: parent
                                width: 48
                                height: 36
                                radius: 18
                                color: navItem.active
                                    ? root.theme.colAccentSoft
                                    : (navItem.hovered ? root.theme.colHover : "transparent")
                                Behavior on color { ColorAnimation { duration: 130 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: navItem.modelData.icon
                                    color: navItem.active
                                        ? root.theme.onAccentSoft
                                        : (navItem.hovered
                                            ? root.theme.colFg : root.theme.colMuted)
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 20
                                    Behavior on color { ColorAnimation { duration: 130 } }
                                }
                            }

                            // Tooltip tên trang khi rê chuột.
                            Rectangle {
                                visible: navItem.hovered
                                z: 10
                                x: navItem.width + 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: navTip.implicitWidth + 18
                                height: 26
                                radius: 13
                                color: root.theme.colRaised
                                border.width: 1
                                border.color: root.theme.colBorder

                                Text {
                                    id: navTip
                                    anchors.centerIn: parent
                                    text: root.t(navItem.modelData.vi, navItem.modelData.en)
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.navigate(navItem.modelData.key)
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 46
                    height: 36
                    radius: 18
                    color: railClose.containsMouse ? root.theme.colHover : "transparent"

                    Behavior on color { ColorAnimation { duration: 130 } }

                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: railClose
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            // ── Vùng nội dung ──────────────────────────────────────────
            Item {
                id: contentArea
                anchors.left: rail.right
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.leftMargin: 14
                anchors.rightMargin: 16
                anchors.topMargin: 14
                anchors.bottomMargin: 12

                // Header: back + overline + tiêu đề lớn + ô tìm kiếm.
                Item {
                    id: headerRow
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 72

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12

                        Rectangle {
                            width: 40
                            height: 40
                            radius: 20
                            anchors.verticalCenter: parent.verticalCenter
                            color: backArea.containsMouse ? root.theme.colHover : root.cardBg
                            border.width: 1
                            border.color: root.theme.colBorder

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: "󰁍"
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: 18
                            }

                            MouseArea {
                                id: backArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.back()
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                text: root.t("CÀI ĐẶT", "SETTINGS")
                                color: root.theme.accent
                                font.family: root.theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                                font.letterSpacing: 0.8
                            }

                            Text {
                                text: root.searchQuery.trim() !== ""
                                    ? root.t("Tìm kiếm", "Search")
                                    : root.pageTitle(root.page)
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: 28
                                font.bold: true
                                font.letterSpacing: -0.4
                            }
                        }
                    }

                    // Ô tìm kiếm dạng pill, lọc các mục cài đặt.
                    Rectangle {
                        id: searchPill
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 196
                        height: 40
                        radius: 20
                        color: root.searchFocused
                            ? root.theme.mixColor(root.cardBg, root.theme.accent, 0.16)
                            : root.cardBg
                        border.width: 1
                        border.color: root.searchFocused
                            ? root.theme.accent : root.theme.colBorder

                        Behavior on color { ColorAnimation { duration: 130 } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰍉"
                                color: root.searchFocused
                                    ? root.theme.accent : root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 15
                            }

                            TextInput {
                                id: searchInput
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 20
                                height: 22
                                color: root.theme.colFg
                                selectionColor: root.theme.accent
                                selectedTextColor: root.theme.onAccent
                                font.family: root.theme.fontFamily
                                font.pixelSize: 12
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                selectByMouse: true
                                onTextEdited: root.searchQuery = text
                                onActiveFocusChanged: root.searchFocused = activeFocus
                                Keys.onEscapePressed: function(event) {
                                    if (root.searchQuery !== "") {
                                        root.searchQuery = ""
                                        searchInput.text = ""
                                    } else {
                                        root.close()
                                    }
                                    event.accepted = true
                                }
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 32
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text === ""
                            text: root.t("Tìm cài đặt…", "Search settings…")
                            color: root.theme.colMuted
                            opacity: 0.75
                            font.family: root.theme.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }

                // Thanh trạng thái / footer.
                Item {
                    id: footerRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 18

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 34
                        spacing: 6

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: !root.busy && root.errorText !== ""
                                ? root.theme.colRed : root.theme.accent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 14
                            elide: Text.ElideRight
                            text: root.busy
                                ? root.theme.tr("working")
                                : (root.errorText !== "" ? root.errorText : root.summary)
                            color: !root.busy && root.errorText !== ""
                                ? root.theme.colRed : root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Esc"
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 9
                    }
                }

                // Vùng trang cuộn.
                Item {
                    id: viewport
                    anchors.top: headerRow.bottom
                    anchors.bottom: footerRow.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.bottomMargin: 6
                    clip: true

                    Flickable {
                        id: contentFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: pageColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: pageColumn
                            width: contentFlick.width - 8
                            spacing: 12

                            // ── Trang kết quả tìm kiếm ────────────────────
                            Column {
                                visible: root.searchQuery.trim() !== ""
                                width: parent.width
                                spacing: 10

                                Text {
                                    visible: root.searchResults.length > 0
                                    text: root.t("KẾT QUẢ", "RESULTS")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Repeater {
                                    model: root.searchResults

                                    delegate: Rectangle {
                                        required property var modelData

                                        width: pageColumn.width
                                        height: 58
                                        radius: 18
                                        color: resultArea.containsMouse
                                            ? root.theme.colHover : root.cardBg
                                        border.width: 1
                                        border.color: root.theme.colBorder

                                        Behavior on color { ColorAnimation { duration: 120 } }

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
                                                color: root.chipBg

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.icon
                                                    color: root.theme.accent
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 15
                                                }
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 34 - 10 - 14
                                                spacing: 1

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: modelData.title
                                                    color: root.theme.colFg
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: modelData.sub
                                                    color: root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                }
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "›"
                                                color: root.theme.colMuted
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 16
                                            }
                                        }

                                        MouseArea {
                                            id: resultArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectSearchResult(modelData.id)
                                        }
                                    }
                                }

                                Text {
                                    visible: root.searchResults.length === 0
                                    width: parent.width
                                    height: 84
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root.t("Không tìm thấy cài đặt nào",
                                        "No settings found")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }

                            // ── Trang Giao diện ──────────────────────────
                            Column {
                                visible: root.searchQuery.trim() === ""
                                    && root.page === "appearance"
                                width: parent.width
                                spacing: 14

                                BarBgPicker {
                                    width: parent.width
                                    theme: root.theme
                                    current: root.theme.barBgMode
                                    onPicked: function(mode) { root.setBarBg(mode) }
                                }

                                Text {
                                    text: root.theme.tr("sectionColors")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Row {
                                    width: parent.width
                                    spacing: 10

                                    // Mở ThemeMenu.
                                    Rectangle {
                                        width: (parent.width - 10) / 2
                                        height: 86
                                        radius: 28
                                        color: colorsArea.containsMouse
                                            ? root.theme.colHover : root.cardBg
                                        border.width: 1
                                        border.color: root.theme.colBorder

                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 10

                                            Rectangle {
                                                width: 38
                                                height: 38
                                                radius: 19
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: root.chipBg

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰏘"
                                                    color: root.theme.accent
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 16
                                                }
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 48
                                                spacing: 1

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.theme.tr("colorsTheme")
                                                    color: root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                }

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.themeLabel
                                                    color: root.theme.colFg
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.accentHex
                                                    color: root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: colorsArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openThemeMenu()
                                        }
                                    }

                                    // Mở bảng chọn hình nền.
                                    Rectangle {
                                        width: (parent.width - 10) / 2
                                        height: 86
                                        radius: 28
                                        color: wallpaperArea.containsMouse
                                            ? root.theme.colHover : root.cardBg
                                        border.width: 1
                                        border.color: root.theme.colBorder

                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 10

                                            Rectangle {
                                                width: 38
                                                height: 38
                                                radius: 19
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: root.chipBg

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰸉"
                                                    color: root.theme.accent
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 16
                                                }
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 48
                                                spacing: 1

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.theme.tr("tabWallpaper")
                                                    color: root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                }

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.wallpaperName
                                                    color: root.theme.colFg
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                Text {
                                                    width: parent.width
                                                    elide: Text.ElideRight
                                                    text: root.t("Bấm để chọn", "Tap to choose")
                                                    color: root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: wallpaperArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openWallpaperPicker()
                                        }
                                    }
                                }

                                // Ngôn ngữ.
                                Item {
                                    width: parent.width
                                    height: 14

                                    Text {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.theme.tr("sectionLanguage")
                                        color: root.theme.colMuted
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 11
                                        font.bold: true
                                        font.letterSpacing: 0.8
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.left: parent.left
                                        anchors.leftMargin: 150
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideRight
                                        text: root.theme.tr("languageHint")
                                        color: root.theme.colMuted
                                        opacity: 0.72
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 8
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: root.exp ? 44 : 38
                                    radius: root.exp ? height / 2 : root.theme.radiusChip
                                    color: root.exp ? root.theme.colWell : root.theme.colSoft
                                    border.width: root.exp ? 0 : 1
                                    border.color: root.theme.colBorder

                                    Row {
                                        anchors.fill: parent
                                        anchors.margins: root.exp ? 4 : 3
                                        spacing: 4

                                        Repeater {
                                            model: [
                                                { "code": "vi", "label": "Tiếng Việt" },
                                                { "code": "en", "label": "English" }
                                            ]

                                            delegate: Rectangle {
                                                required property var modelData

                                                readonly property bool active:
                                                    root.theme.language === modelData.code

                                                width: (parent.width - 4) / 2
                                                height: parent.height
                                                radius: root.exp ? height / 2 : 7
                                                color: active
                                                    ? (root.exp
                                                        ? root.theme.accent
                                                        : Qt.rgba(root.theme.accent.r,
                                                            root.theme.accent.g,
                                                            root.theme.accent.b, 0.30))
                                                    : "transparent"
                                                border.width: active && !root.exp ? 1 : 0
                                                border.color: Qt.rgba(root.theme.accent.r,
                                                    root.theme.accent.g,
                                                    root.theme.accent.b, 0.7)

                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    color: active
                                                        ? (root.exp
                                                            ? root.theme.onAccent
                                                            : root.theme.colFg)
                                                        : root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: root.theme.fsSm
                                                    font.bold: active
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.setLanguage(modelData.code)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Trang Kiểu bar ───────────────────────────
                            Column {
                                visible: root.searchQuery.trim() === ""
                                    && root.page === "barstyle"
                                width: parent.width
                                spacing: 12

                                Text {
                                    text: root.t("MẪU BAR", "BAR PRESETS")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Row {
                                    width: parent.width
                                    spacing: 8

                                    BarPresetCard {
                                        width: (parent.width - 24) / 4
                                        theme: root.theme
                                        mode: "old"
                                        active: root.theme.barPresetMode === "old"
                                        onPicked: root.setBarPreset("old")
                                    }

                                    BarPresetCard {
                                        width: (parent.width - 24) / 4
                                        theme: root.theme
                                        mode: "island"
                                        active: root.theme.barPresetMode === "island"
                                        onPicked: root.setBarPreset("island")
                                    }

                                    BarPresetCard {
                                        width: (parent.width - 24) / 4
                                        theme: root.theme
                                        mode: "utility"
                                        active: root.theme.barPresetMode === "utility"
                                        onPicked: root.setBarPreset("utility")
                                    }

                                    BarPresetCard {
                                        width: (parent.width - 24) / 4
                                        theme: root.theme
                                        mode: "style4"
                                        active: root.theme.barPresetMode === "style4"
                                        onPicked: root.setBarPreset("style4")
                                    }
                                }

                                Text {
                                    text: root.t("KÍCH THƯỚC BAR", "BAR SIZE")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: sizeColumn.implicitHeight + 32
                                    radius: 28
                                    color: root.exp ? root.theme.colWell : root.cardBg
                                    border.width: 1
                                    border.color: root.theme.colBorder

                                    Column {
                                        id: sizeColumn
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 16
                                        spacing: 10

                                        Item {
                                            width: parent.width
                                            height: 20

                                            Text {
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.t("Chiều cao bar", "Bar height")
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.barSizeShown + " px"
                                                color: root.theme.accent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }
                                        }

                                        BarSizeSlider {
                                            width: parent.width
                                            theme: root.theme
                                            value: root.barSizeShown
                                            from: 22
                                            to: 64
                                            onMoved: function(px) { root.setBarHeight(px) }
                                            onCommitted: function(px) { root.setBarHeight(px) }
                                        }

                                        Row {
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: [
                                                    { "px": 34, "vi": "Gọn", "en": "Slim" },
                                                    { "px": 40, "vi": "Vừa", "en": "Default" },
                                                    { "px": 48, "vi": "Cao", "en": "Tall" },
                                                    { "px": 56, "vi": "Đại", "en": "Large" }
                                                ]

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    readonly property bool active: root.barSizeShown === modelData.px

                                                    width: (parent.width - 24) / 4
                                                    height: 36
                                                    radius: 18
                                                    color: active
                                                        ? root.theme.accent
                                                        : (sizeChipArea.containsMouse
                                                            ? root.theme.colHover
                                                            : root.chipBg)
                                                    border.width: active ? 0 : 1
                                                    border.color: root.theme.colBorder

                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: root.t(modelData.vi, modelData.en)
                                                        color: active
                                                            ? root.theme.onAccent
                                                            : root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: sizeChipArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.setBarHeight(modelData.px)
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            wrapMode: Text.WordWrap
                                            text: root.t("Kéo để đổi chiều cao bar (22–64 px). Thay đổi áp dụng ngay.",
                                                "Drag to resize the bar (22–64 px). Changes apply instantly.")
                                            color: root.theme.colMuted
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 9
                                        }
                                    }
                                }

                                Text {
                                    text: "STYLE 4"
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: style4Column.implicitHeight + 32
                                    radius: 28
                                    color: root.exp ? root.theme.colWell : root.cardBg
                                    border.width: 1
                                    border.color: root.theme.colBorder

                                    Column {
                                        id: style4Column
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 16
                                        spacing: 10

                                        Item {
                                            width: parent.width
                                            height: 18

                                            Text {
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.t("Khung bo nhóm", "Group frames")
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.theme.style4FrameOn
                                                    ? root.t("Bật", "On")
                                                    : root.t("Tắt", "Off")
                                                color: root.theme.accent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        Row {
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: [
                                                    { "value": "off", "vi": "Tắt", "en": "Off" },
                                                    { "value": "on", "vi": "Khung bo", "en": "Capsule" }
                                                ]

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    readonly property bool active: (modelData.value === "on")
                                                        === root.theme.style4FrameOn

                                                    width: (parent.width - 8) / 2
                                                    height: 36
                                                    radius: 18
                                                    color: active
                                                        ? root.theme.accent
                                                        : (chipArea.containsMouse
                                                            ? root.theme.colHover
                                                            : root.chipBg)
                                                    border.width: active ? 0 : 1
                                                    border.color: root.theme.colBorder
                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: root.t(modelData.vi, modelData.en)
                                                        color: active
                                                            ? root.theme.onAccent
                                                            : root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: chipArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.setStyle4Frame(modelData.value)
                                                    }
                                                }
                                            }
                                        }

                                        Item {
                                            width: parent.width
                                            height: 18

                                            Text {
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.t("Cỡ icon", "Icon size")
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.theme.style4IconSize + " px"
                                                color: root.theme.accent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        Row {
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: [
                                                    { "px": 14, "vi": "Nhỏ", "en": "Small" },
                                                    { "px": 16, "vi": "Vừa", "en": "Medium" },
                                                    { "px": 18, "vi": "Lớn", "en": "Large" },
                                                    { "px": 20, "vi": "Đại", "en": "XL" }
                                                ]

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    readonly property bool active: root.theme.style4IconSize
                                                        === modelData.px

                                                    width: (parent.width - 24) / 4
                                                    height: 36
                                                    radius: 18
                                                    color: active
                                                        ? root.theme.accent
                                                        : (chipArea.containsMouse
                                                            ? root.theme.colHover
                                                            : root.chipBg)
                                                    border.width: active ? 0 : 1
                                                    border.color: root.theme.colBorder
                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: root.t(modelData.vi, modelData.en)
                                                        color: active
                                                            ? root.theme.onAccent
                                                            : root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: chipArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.setStyle4Icons(modelData.px)
                                                    }
                                                }
                                            }
                                        }

                                        Item {
                                            width: parent.width
                                            height: 18

                                            Text {
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.t("Workspace pill", "Workspace pills")
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.theme.style4WorkspaceMode === "knob"
                                                    ? root.t("Núm", "Knob")
                                                    : root.t("Nút", "Button")
                                                color: root.theme.accent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        Row {
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: [
                                                    { "value": "knob", "vi": "Núm (chấm)", "en": "Knob (dots)" },
                                                    { "value": "button", "vi": "Nút (pill to)", "en": "Button (big pill)" }
                                                ]

                                                delegate: Rectangle {
                                                    required property var modelData
                                                    readonly property bool active: root.theme.style4WorkspaceMode
                                                        === modelData.value

                                                    width: (parent.width - 8) / 2
                                                    height: 36
                                                    radius: 18
                                                    color: active
                                                        ? root.theme.accent
                                                        : (chipArea.containsMouse
                                                            ? root.theme.colHover
                                                            : root.chipBg)
                                                    border.width: active ? 0 : 1
                                                    border.color: root.theme.colBorder
                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: root.t(modelData.vi, modelData.en)
                                                        color: active
                                                            ? root.theme.onAccent
                                                            : root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }

                                                    MouseArea {
                                                        id: chipArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.setStyle4Workspace(modelData.value)
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            wrapMode: Text.WordWrap
                                            text: root.t("Khung bo, cỡ icon và kiểu workspace chỉ áp dụng cho Style 4.",
                                                "Group frames, icon size and workspace style apply to Style 4 only.")
                                            color: root.theme.colMuted
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 9
                                        }
                                    }
                                }
                            }

                            // ── Trang Thông báo ──────────────────────────
                            Column {
                                visible: root.searchQuery.trim() === ""
                                    && root.page === "notifications"
                                width: parent.width
                                spacing: 12

                                Text {
                                    text: root.theme.tr("sectionNotifications")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    id: dndCard

                                    readonly property bool isOn: root.notifManager
                                        ? root.notifManager.dndOn : false
                                    readonly property int count: root.notifManager
                                        ? root.notifManager.count : 0

                                    width: parent.width
                                    height: 82
                                    radius: 28
                                    color: dndArea.containsMouse
                                        ? (isOn
                                            ? root.theme.mixColor(root.chipBg, root.theme.accent, 0.12)
                                            : root.theme.colHover)
                                        : (isOn ? root.chipBg : root.cardBg)
                                    border.width: 1
                                    border.color: isOn
                                        ? root.theme.mixColor(root.theme.colSoft, root.theme.accent, 0.38)
                                        : root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Row {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 12

                                        Rectangle {
                                            width: 38
                                            height: 38
                                            radius: 19
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: root.theme.accent

                                            Text {
                                                anchors.centerIn: parent
                                                text: dndCard.isOn ? "󰂛" : "󰂚"
                                                color: root.theme.onAccent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 16
                                            }
                                        }

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width - 38 - 12 - 48 - 12
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: root.theme.tr("dndLong")
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 13
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: dndCard.isOn
                                                    ? root.t("Đang bật · ẩn thông báo",
                                                        "On · notifications hidden")
                                                    : root.t("Đang tắt", "Off")
                                                color: root.theme.colMuted
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 9
                                            }
                                        }

                                        // Công tắc bật/tắt.
                                        Rectangle {
                                            width: 48
                                            height: 28
                                            radius: 14
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: dndCard.isOn
                                                ? root.theme.accent : root.theme.colWell
                                            border.width: 1
                                            border.color: dndCard.isOn
                                                ? "transparent" : root.theme.colBorder

                                            Behavior on color { ColorAnimation { duration: 140 } }

                                            Rectangle {
                                                width: 22
                                                height: 22
                                                radius: 11
                                                y: 2
                                                x: dndCard.isOn ? parent.width - width - 3 : 3
                                                color: dndCard.isOn
                                                    ? root.theme.onAccent : root.theme.colMuted

                                                Behavior on x {
                                                    NumberAnimation {
                                                        duration: 160
                                                        easing.type: Easing.OutCubic
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: dndArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.notifManager)
                                                root.notifManager.dndOn = !root.notifManager.dndOn
                                        }
                                    }
                                }

                                // Thẻ xoá thông báo.
                                Rectangle {
                                    id: clearCard
                                    readonly property bool canClear: dndCard.count > 0

                                    width: parent.width
                                    height: 72
                                    radius: 28
                                    color: clearCard.canClear && clearArea.containsMouse
                                        ? root.theme.colHover : root.cardBg
                                    border.width: 1
                                    border.color: root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    Row {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 12

                                        Rectangle {
                                            width: 38
                                            height: 38
                                            radius: 19
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: root.chipBg

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰂛"
                                                color: root.theme.accent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 16
                                            }
                                        }

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width - 38 - 12 - clearPill.width - 12
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: root.t("Thông báo đang có",
                                                    "Active notifications")
                                                color: root.theme.colMuted
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 9
                                            }

                                            Text {
                                                width: parent.width
                                                elide: Text.ElideRight
                                                text: dndCard.count + " " + root.t("thông báo", "notifications")
                                                color: clearCard.canClear
                                                    ? root.theme.colFg : root.theme.colMuted
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        Rectangle {
                                            id: clearPill
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: clearPillText.implicitWidth + 24
                                            height: 32
                                            radius: 16
                                            color: root.theme.accent
                                            opacity: clearCard.canClear ? 1 : 0.38

                                            Behavior on opacity { NumberAnimation { duration: 120 } }

                                            Text {
                                                id: clearPillText
                                                anchors.centerIn: parent
                                                text: root.t("Xoá tất cả", "Clear all")
                                                color: root.theme.onAccent
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: clearArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: clearCard.canClear
                                            ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (root.notifManager && clearCard.canClear)
                                                root.notifManager.clearAll()
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: root.t("Bấm vào thẻ để bật/tắt hoặc xoá; menu này đồng bộ với Control Center.",
                                        "Tap a card to toggle or clear; this menu stays in sync with Control Center.")
                                    color: root.theme.colMuted
                                    opacity: 0.8
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            // ── Trang Hệ thống ───────────────────────────
                            Column {
                                visible: root.searchQuery.trim() === ""
                                    && root.page === "system"
                                width: parent.width
                                spacing: 12

                                Text {
                                    text: root.theme.tr("sectionSystem")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                Row {
                                    id: powerRow
                                    width: parent.width
                                    spacing: 10

                                    Repeater {
                                        model: [
                                            { "key": "lock", "icon": "",
                                              "vi": "Khoá", "en": "Lock", "danger": false },
                                            { "key": "suspend", "icon": "",
                                              "vi": "Ngủ", "en": "Suspend", "danger": false },
                                            { "key": "logout", "icon": "󰍃",
                                              "vi": "Đăng xuất", "en": "Log out", "danger": false },
                                            { "key": "reboot", "icon": "󰜉",
                                              "vi": "Khởi động lại", "en": "Reboot", "danger": true },
                                            { "key": "shutdown", "icon": "󰐥",
                                              "vi": "Tắt máy", "en": "Shut down", "danger": true }
                                        ]

                                        delegate: Rectangle {
                                            required property var modelData

                                            readonly property bool armed: modelData.danger === true
                                                && root.confirmPower === modelData.key
                                            readonly property bool hovered: powerArea.containsMouse

                                            width: (powerRow.width - 40) / 5
                                            height: 82
                                            radius: 18
                                            color: armed
                                                ? root.theme.colRed
                                                : (hovered ? root.theme.colHover : root.cardBg)
                                            border.width: 1
                                            border.color: armed
                                                ? root.theme.colRed : root.theme.colBorder

                                            Behavior on color { ColorAnimation { duration: 130 } }

                                            Column {
                                                anchors.centerIn: parent
                                                width: parent.width - 8
                                                spacing: 5

                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData.icon
                                                    color: armed
                                                        ? root.theme.onColor(root.theme.colRed)
                                                        : (hovered
                                                            ? root.theme.accent : root.theme.colFg)
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 18
                                                }

                                                Text {
                                                    width: parent.width
                                                    horizontalAlignment: Text.AlignHCenter
                                                    elide: Text.ElideRight
                                                    text: armed
                                                        ? root.theme.tr("confirm")
                                                        : root.t(modelData.vi, modelData.en)
                                                    color: armed
                                                        ? root.theme.onColor(root.theme.colRed)
                                                        : root.theme.colMuted
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                    font.bold: armed
                                                }
                                            }

                                            MouseArea {
                                                id: powerArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.triggerPower(modelData.key)
                                            }
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    text: root.confirmPower === "reboot"
                                        ? root.theme.tr("confirmReboot")
                                        : (root.confirmPower === "shutdown"
                                            ? root.theme.tr("confirmShutdown")
                                            : root.theme.tr("powerHint"))
                                    color: root.confirmPower !== ""
                                        ? root.theme.colRed : root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 10
                                    font.bold: root.confirmPower !== ""
                                }
                            }

                            // ── Trang Giới thiệu (About) ─────────────────
                            Column {
                                visible: root.searchQuery.trim() === ""
                                    && root.page === "about"
                                width: parent.width
                                spacing: 12

                                // Hero card: logo hành tinh + tên + chip phiên bản + mô tả + 2 nút.
                                Rectangle {
                                    id: heroCard
                                    width: parent.width
                                    height: 186
                                    radius: 26
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: root.heroTop }
                                        GradientStop { position: 1.0; color: root.heroBottom }
                                    }
                                    border.width: 1
                                    border.color: root.theme.mixColor(root.theme.colBorder,
                                        root.theme.accent, 0.35)
                                    clip: true

                                    // Hình trang trí mờ bên phải cho có chiều sâu.
                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: 20
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰒓"
                                        color: root.theme.accent
                                        opacity: 0.06
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 150
                                    }

                                    // Logo kiểu hành tinh có quầng như ảnh DarkShadowShell.
                                    Item {
                                        id: heroLogo
                                        x: 22
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 98
                                        height: 98

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 96
                                            height: 30
                                            radius: 15
                                            color: "transparent"
                                            border.width: 2
                                            border.color: root.theme.mixColor(root.theme.accent,
                                                "#ffffff", 0.25)
                                            rotation: -24
                                            opacity: 0.85
                                        }

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: 70
                                            height: 70
                                            radius: 35
                                            gradient: Gradient {
                                                GradientStop {
                                                    position: 0.0
                                                    color: root.theme.mixColor(
                                                        root.theme.accent, "#ffffff", 0.18)
                                                }
                                                GradientStop {
                                                    position: 1.0
                                                    color: root.theme.mixColor(
                                                        root.theme.accent,
                                                        root.theme.colPurple, 0.52)
                                                }
                                            }
                                            border.width: 1
                                            border.color: root.theme.mixColor(root.theme.accent,
                                                "#ffffff", 0.5)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒓"
                                                color: root.theme.onColor(root.theme.accent)
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 28
                                            }
                                        }

                                        Rectangle {
                                            x: 70
                                            y: 18
                                            width: 9
                                            height: 9
                                            radius: 4.5
                                            color: root.theme.accent
                                        }
                                    }

                                    Column {
                                        x: heroLogo.x + heroLogo.width + 14
                                        width: parent.width - x - 22
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 8

                                        Row {
                                            spacing: 8

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "Quickshell Desktop"
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 20
                                                font.bold: true
                                            }

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: versionText.implicitWidth + 14
                                                height: 20
                                                radius: 10
                                                color: root.theme.accent

                                                Text {
                                                    id: versionText
                                                    anchors.centerIn: parent
                                                    text: "v1.0"
                                                    color: root.theme.onAccent
                                                    font.family: root.theme.fontFamily
                                                    font.pixelSize: 9
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            text: root.t(
                                                "Giao diện Quickshell theo phong cách Material 3 Expressive, gọn nhẹ và đồng bộ với theme của bạn.",
                                                "A Material 3 Expressive Quickshell desktop that stays in sync with your theme.")
                                            color: root.theme.colMuted
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 10
                                            lineHeight: 1.25
                                        }

                                        Row {
                                            spacing: 8

                                            Rectangle {
                                                width: primaryRow.implicitWidth + 26
                                                height: 34
                                                radius: 17
                                                color: primaryArea.containsMouse
                                                    ? root.theme.mixColor(root.theme.accent,
                                                        "#ffffff", 0.12)
                                                    : root.theme.accent

                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                Row {
                                                    id: primaryRow
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "󰏘"
                                                        color: root.theme.onAccent
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 13
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: root.t("Đổi giao diện", "Appearance")
                                                        color: root.theme.onAccent
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }
                                                }

                                                MouseArea {
                                                    id: primaryArea
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.openThemeMenu()
                                                }
                                            }

                                            Rectangle {
                                                width: ghRow.implicitWidth + 24
                                                height: 34
                                                radius: 17
                                                color: root.theme.mixColor(root.cardBg,
                                                    root.theme.accent, ghArea.containsMouse ? 0.22 : 0.12)
                                                border.width: 1
                                                border.color: root.theme.mixColor(root.theme.colBorder,
                                                    root.theme.accent, 0.35)

                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                Row {
                                                    id: ghRow
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "󰊤"
                                                        color: root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 13
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "GitHub"
                                                        color: root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                    }
                                                }

                                                MouseArea {
                                                    id: ghArea
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.openUrl("https://github.com/NguyenNoname/rlinux")
                                                }
                                            }
                                        }
                                    }
                                }

                                Text {
                                    text: root.t("MÁY NÀY", "THIS COMPUTER")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    font.letterSpacing: 0.8
                                }

                                // Lưới thông tin máy 2 cột giống mục "This computer".
                                Grid {
                                    id: aboutGrid
                                    width: parent.width
                                    columns: 2
                                    spacing: 10

                                    Repeater {
                                        model: root.aboutCards

                                        delegate: Rectangle {
                                            required property var modelData

                                            width: (aboutGrid.width - 10) / 2
                                            height: 64
                                            radius: 18
                                            color: root.cardBg
                                            border.width: 1
                                            border.color: root.theme.colBorder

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
                                                    color: root.chipBg

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modelData.icon
                                                        color: root.theme.accent
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 15
                                                    }
                                                }

                                                Column {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 44
                                                    spacing: 2

                                                    Text {
                                                        text: modelData.label
                                                        color: root.theme.colMuted
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 8
                                                    }

                                                    Text {
                                                        width: parent.width
                                                        elide: Text.ElideRight
                                                        text: modelData.value
                                                        color: root.theme.colFg
                                                        font.family: root.theme.fontFamily
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Thanh cuộn mảnh, chỉ hiện khi nội dung dài hơn viewport.
                    Rectangle {
                        visible: contentFlick.contentHeight > contentFlick.height + 1
                        width: 3
                        radius: 1.5
                        color: root.theme.colBorder
                        x: viewport.width - 4
                        y: contentFlick.visibleArea.yPosition * viewport.height
                        height: Math.max(24,
                            contentFlick.visibleArea.heightRatio * viewport.height)
                    }
                }
            }
        }
    }
}
