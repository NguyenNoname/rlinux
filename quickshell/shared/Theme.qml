import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // --- State do bar-theme.py ghi ---
    readonly property string statePath: Quickshell.env("HOME") + "/.config/quickshell/generated/bar-theme.json"
    readonly property string catalogPath: Quickshell.shellDir + "/shared/catppuccin.json"

    property var rawState: ({})
    property var themeState: ({})
    property var catalogState: ({})

    property FileView themeFile: FileView {
        path: root.statePath
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: themeFile.reload()
        onTextChanged: root.reloadState()
        Component.onCompleted: root.reloadState()
    }

    property FileView catalogFile: FileView {
        path: root.catalogPath
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: catalogFile.reload()
        onTextChanged: root.reloadCatalog()
        Component.onCompleted: root.reloadCatalog()
    }

    // --- Ngôn ngữ giao diện (dùng chung cho theme menu và control center) ---
    readonly property string uiSettingsPath: Quickshell.env("HOME")
        + "/.config/quickshell/generated/ui-settings.json"
    property string language: "vi"
    property FileView uiSettingsFile: FileView {
        path: root.uiSettingsPath
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: uiSettingsFile.reload()
        onTextChanged: root.reloadLanguage()
    }

    function reloadLanguage() {
        try {
            var settings = JSON.parse(uiSettingsFile.text() || "{}")
            if (settings.language === "vi" || settings.language === "en")
                language = settings.language
        } catch (e) {
            // giữ nguyên ngôn ngữ hiện tại nếu file hỏng
        }
    }

    Component.onCompleted: root.reloadLanguage()

    function setLanguage(code) {
        if (code !== "vi" && code !== "en")
            return
        language = code
        uiSettingsFile.setText(JSON.stringify({ "language": code }, null, 2) + "\n")
    }

    readonly property var strings: ({
        "vi": {
            "tabThemes": "Theme",
            "tabWallpaper": "Hình nền",
            "tabCustom": "Tùy chỉnh",
            "barTheme": "Theme thanh bar",
            "working": "Đang xử lý…",
            "gruvboxWarm": "mặc định · ấm",
            "accentCount": "ACCENT · %1 MÀU",
            "accent": "ACCENT",
            "gruvboxAccentHint": "Accent Gruvbox đổi được; màu khác ở tab Tùy chỉnh.",
            "openCustom": "Mở Custom",
            "hexAccent": "Hex accent…",
            "apply": "Áp dụng",
            "contrastNote": "Đã tăng độ tương phản cho nền %1: %2",
            "dark": "tối",
            "light": "sáng",
            "noWallpaper": "Chưa có wallpaper",
            "paletteEmpty": "Chưa có palette. Bấm Auto để trích màu từ wallpaper hiện tại.",
            "accentFromWallpaper": "accent từ wallpaper",
            "wallpaperSurfaces": "Nền Gruvbox · accent từ wallpaper",
            "wallpaperTitle": "Hình nền",
            "wallpaperChoose": "Chọn hình nền",
            "wallpaperSearch": "Tìm hình nền…",
            "wallpaperEmpty": "Chưa có hình nền nào",
            "wallpaperNoMatch": "Không có hình nền khớp tìm kiếm",
            "wallpaperDirHint": "Thêm ảnh vào ~/Pictures/Wallpapers",
            "wallpaperCount": "%1 ảnh",
            "wallpaperRandom": "Ngẫu nhiên",
            "wallpaperApplying": "Đang đổi hình nền…",
            "wallpaperCurrent": "Đang dùng",
            "wallpaperHint": "↑↓←→ chọn · Enter áp dụng · Esc đóng",
            "wallpaperError": "Không đổi được hình nền.",
            "barBg": "NỀN BAR",
            "barBgDefault": "Đen mặc định",
            "barBgTheme": "Đen theo theme",
            "customColor": "MÀU TỰ CHỌN",
            "recent": "GẦN ĐÂY",
            "fromWallpaper": "Lấy từ wallpaper",
            "pickOnScreen": "Chọn trên màn hình",
            "customSurfaces": "Nền Gruvbox · accent tự chọn",
            "invalidHex": "Nhập màu hex, ví dụ #c49c84.",
            "reset": "Mặc định",
            "ready": "sẵn sàng",
            "up": "hoạt động %1",
            "appearance": "Giao diện",
            "wallpaperAccent": "Accent từ wallpaper",
            "customAccent": "Accent tự chọn",
            "noMedia": "Không có media",
            "nothingPlaying": "Không phát gì",
            "notifications": "Thông báo",
            "notificationsCount": "Thông báo (%1)",
            "clear": "Xóa",
            "dndOn": "Đang bật không làm phiền",
            "noNotifications": "Không có thông báo",
            "notifHint": "Thông báo từ ứng dụng sẽ hiện ở đây",
            "wifi": "Wi-Fi",
            "bluetooth": "Bluetooth",
            "night": "Ban đêm",
            "caffeine": "Caffeine",
            "obs": "OBS",
            "dnd": "DND",
            "themeLoadError": "Không cập nhật được theme thanh bar.",
            "accentReset": "Về teal",
            "language": "Ngôn ngữ",
            "notification": "Thông báo",
            "pick": "Chọn",
            "styleTitle": "PHONG CÁCH",
            "styleClassic": "Utility",
            "styleClassicHint": "Full-width · ngày, cava, thời tiết, stats",
            "styleExpressive": "Island",
            "styleExpressiveHint": "Đảo gọn · giờ, workspace, status",
            "on": "Bật",
            "off": "Tắt",
            "settings": "Cài đặt",
            "settingsSubtitle": "Giao diện & hệ thống",
            "sectionAppearance": "GIAO DIỆN",
            "sectionLanguage": "NGÔN NGỮ",
            "sectionColors": "MÀU SẮC & HÌNH NỀN",
            "sectionNotifications": "THÔNG BÁO",
            "sectionSystem": "HỆ THỐNG",
            "languageHint": "Ngôn ngữ của bar và các menu",
            "colorsHint": "Chọn theme, màu accent và hình nền",
            "dndLong": "Không làm phiền",
            "lock": "Khoá",
            "suspend": "Ngủ",
            "logout": "Đăng xuất",
            "reboot": "Khởi động lại",
            "shutdown": "Tắt máy",
            "confirm": "Xác nhận?",
            "confirmReboot": "Bấm lần nữa để khởi động lại",
            "confirmShutdown": "Bấm lần nữa để tắt máy",
            "powerHint": "Bấm 2 lần để khởi động lại hoặc tắt máy",
            "mute": "Tắt tiếng",
            "mediaPlay": "Phát / tạm dừng",
            "refreshWeather": "Cập nhật thời tiết",
            "clearNotifs": "Xoá thông báo",
            "brightness": "Độ sáng",
            "homeFolder": "Thư mục nhà",
            "terminal": "Terminal",
            "screenshot": "Chụp màn hình",
            "colorsTheme": "Màu sắc & theme",
            "apps": "Ứng dụng"
        },
        "en": {
            "tabThemes": "Themes",
            "tabWallpaper": "Wallpaper",
            "tabCustom": "Custom",
            "barTheme": "Bar theme",
            "working": "Working…",
            "gruvboxWarm": "default · warm",
            "accentCount": "ACCENT · %1 COLORS",
            "accent": "ACCENT",
            "gruvboxAccentHint": "Gruvbox accent is customizable; more colors in Custom tab.",
            "openCustom": "Open Custom",
            "hexAccent": "Hex accent…",
            "apply": "Apply",
            "contrastNote": "Contrast adjusted for %1 background: %2",
            "dark": "dark",
            "light": "light",
            "noWallpaper": "No wallpaper",
            "paletteEmpty": "No palette yet. Press Auto to extract colors from the current wallpaper.",
            "accentFromWallpaper": "accent from wallpaper",
            "wallpaperSurfaces": "Gruvbox surfaces · accent from wallpaper",
            "wallpaperTitle": "Wallpapers",
            "wallpaperChoose": "Choose wallpaper",
            "wallpaperSearch": "Search wallpapers…",
            "wallpaperEmpty": "No wallpapers yet",
            "wallpaperNoMatch": "No wallpapers match your search",
            "wallpaperDirHint": "Add images to ~/Pictures/Wallpapers",
            "wallpaperCount": "%1 images",
            "wallpaperRandom": "Random",
            "wallpaperApplying": "Applying…",
            "wallpaperCurrent": "Current",
            "wallpaperHint": "↑↓←→ browse · Enter apply · Esc close",
            "wallpaperError": "Could not change the wallpaper.",
            "barBg": "BAR BACKGROUND",
            "barBgDefault": "Default black",
            "barBgTheme": "Theme black",
            "customColor": "CUSTOM COLOR",
            "recent": "RECENT",
            "fromWallpaper": "Use wallpaper",
            "pickOnScreen": "Pick on screen",
            "customSurfaces": "Gruvbox surfaces · custom accent",
            "invalidHex": "Enter a hex color, for example #c49c84.",
            "reset": "Reset",
            "ready": "ready",
            "up": "up %1",
            "appearance": "Appearance",
            "wallpaperAccent": "Wallpaper accent",
            "customAccent": "Custom accent",
            "noMedia": "No Media",
            "nothingPlaying": "Nothing playing",
            "notifications": "Notifications",
            "notificationsCount": "Notifications (%1)",
            "clear": "Clear",
            "dndOn": "Do not disturb is on",
            "noNotifications": "No notifications",
            "notifHint": "Notifications from apps show up here",
            "wifi": "Wi-Fi",
            "bluetooth": "Bluetooth",
            "night": "Night",
            "caffeine": "Caffeine",
            "obs": "OBS",
            "dnd": "DND",
            "themeLoadError": "Could not update the bar theme.",
            "accentReset": "Back to teal",
            "language": "Language",
            "notification": "Notification",
            "pick": "Pick",
            "styleTitle": "STYLE",
            "styleClassic": "Utility",
            "styleClassicHint": "Full-width · date, cava, weather, stats",
            "styleExpressive": "Island",
            "styleExpressiveHint": "Compact island · clock, workspaces, status",
            "on": "On",
            "off": "Off",
            "settings": "Settings",
            "settingsSubtitle": "Appearance & system",
            "sectionAppearance": "APPEARANCE",
            "sectionLanguage": "LANGUAGE",
            "sectionColors": "COLORS & WALLPAPER",
            "sectionNotifications": "NOTIFICATIONS",
            "sectionSystem": "SYSTEM",
            "languageHint": "Language for the bar and menus",
            "colorsHint": "Pick themes, accent colors and wallpaper",
            "dndLong": "Do not disturb",
            "lock": "Lock",
            "suspend": "Sleep",
            "logout": "Log out",
            "reboot": "Restart",
            "shutdown": "Shut down",
            "confirm": "Confirm?",
            "confirmReboot": "Click again to restart",
            "confirmShutdown": "Click again to shut down",
            "powerHint": "Double-click to restart or shut down",
            "mute": "Mute",
            "mediaPlay": "Play / pause",
            "refreshWeather": "Refresh weather",
            "clearNotifs": "Clear notifications",
            "brightness": "Brightness",
            "homeFolder": "Home folder",
            "terminal": "Terminal",
            "screenshot": "Screenshot",
            "colorsTheme": "Colors & themes",
            "apps": "Applications"
        }
    })

    function tr(key, first, second) {
        var table = strings[language] || strings.vi
        var value = table[key]
        if (value === undefined)
            return key
        if (first !== undefined)
            value = value.replace("%1", String(first))
        if (second !== undefined)
            value = value.replace("%2", String(second))
        return value
    }

    readonly property var weekdayLabels: language === "vi"
        ? ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
        : ["M", "T", "W", "T", "F", "S", "S"]

    // Tên thứ đầy đủ cho tiêu đề Control Center / Settings.
    readonly property var weekdayLong: language === "vi"
        ? ["Chủ Nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
        : ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    // Không dựa vào locale hệ thống (máy có thể chưa cài vi_VN).
    readonly property var monthNames: language === "vi"
        ? ["Tháng 1", "Tháng 2", "Tháng 3", "Tháng 4", "Tháng 5", "Tháng 6",
           "Tháng 7", "Tháng 8", "Tháng 9", "Tháng 10", "Tháng 11", "Tháng 12"]
        : ["January", "February", "March", "April", "May", "June",
           "July", "August", "September", "October", "November", "December"]

    readonly property string dateLocale: language === "vi" ? "vi_VN" : "en_US"

    function validHex(value) {
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value)
    }

    function validThemeId(value) {
        return value === "gruvbox"
            || value === "catppuccin-latte"
            || value === "catppuccin-frappe"
            || value === "catppuccin-macchiato"
            || value === "catppuccin-mocha"
    }

    function flavorKey(themeId) {
        if (typeof themeId !== "string" || themeId.indexOf("catppuccin-") !== 0)
            return ""
        return themeId.substring("catppuccin-".length)
    }

    readonly property var flavors: (catalogState && catalogState.flavors)
        ? catalogState.flavors
        : ({})
    readonly property var accentOrder: (catalogState && Array.isArray(catalogState.accents))
        ? catalogState.accents
        : ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach",
           "yellow", "green", "teal", "sky", "sapphire", "blue", "lavender"]

    function flavorFor(themeId) {
        var key = flavorKey(themeId)
        return key !== "" && flavors[key] ? flavors[key] : null
    }

    function defaultAccentFor(themeId) {
        if (themeId === "gruvbox" || !validThemeId(themeId))
            return "#5fb3a1"
        var flavor = flavorFor(themeId)
        if (flavor && flavor.accents && flavor.defaultAccent && flavor.accents[flavor.defaultAccent])
            return flavor.accents[flavor.defaultAccent].hex
        return "#5fb3a1"
    }

    function resolveSeed(seed, themeId) {
        if (!validHex(seed))
            seed = defaultAccentFor(themeId)
        var flavor = flavorFor(themeId)
        if (flavor && flavor.accents) {
            var keys = Object.keys(flavor.accents)
            for (var i = 0; i < keys.length; i++) {
                var accent = flavor.accents[keys[i]]
                if (accent && typeof accent.hex === "string"
                        && accent.hex.toLowerCase() === seed.toLowerCase()) {
                    return validHex(accent.onBase) ? accent.onBase : seed
                }
            }
        }
        return seed
    }

    function defaultThemeAccents() {
        var result = { "gruvbox": "#5fb3a1" }
        var ids = ["catppuccin-latte", "catppuccin-frappe", "catppuccin-macchiato", "catppuccin-mocha"]
        for (var i = 0; i < ids.length; i++)
            result[ids[i]] = defaultAccentFor(ids[i])
        return result
    }

    function normalizeState(raw) {
        var data = (raw && typeof raw === "object") ? raw : ({})

        var mode = data.mode
        if (mode !== "theme" && mode !== "wallpaper" && mode !== "custom")
            mode = (mode === "picker") ? "wallpaper" : "theme"

        var themeId = validThemeId(data.theme) ? data.theme : "gruvbox"
        if (mode !== "theme")
            themeId = "gruvbox"
        var lastTheme = validThemeId(data.lastTheme)
            ? data.lastTheme
            : (mode === "theme" ? themeId : "gruvbox")

        var themeAccents = defaultThemeAccents()
        if (data.themeAccents && typeof data.themeAccents === "object") {
            var keys = Object.keys(data.themeAccents)
            for (var i = 0; i < keys.length; i++) {
                if (validThemeId(keys[i]) && validHex(data.themeAccents[keys[i]]))
                    themeAccents[keys[i]] = data.themeAccents[keys[i]].toLowerCase()
            }
        }

        var fallbackAccent = validHex(data.accent) ? data.accent.toLowerCase() : ""
        var accentSeed = validHex(data.accentSeed)
            ? data.accentSeed.toLowerCase()
            : (fallbackAccent !== "" ? fallbackAccent : themeAccents[themeId])
        var customAccent = validHex(data.customAccent)
            ? data.customAccent.toLowerCase()
            : (fallbackAccent !== "" ? fallbackAccent : "#588cb2")

        // State v1 chưa có memory theo theme. Giữ accent Gruvbox cũ ở custom,
        // còn tab Themes quay về accent mặc định.
        if ((parseInt(data.schema) || 1) < 2 && fallbackAccent !== "")
            customAccent = fallbackAccent
        if (mode === "theme" && fallbackAccent === "")
            fallbackAccent = resolveSeed(themeAccents[themeId], themeId)

        var recent = []
        if (Array.isArray(data.recentAccents)) {
            for (var r = 0; r < data.recentAccents.length && recent.length < 8; r++) {
                var value = data.recentAccents[r]
                if (validHex(value) && recent.indexOf(value.toLowerCase()) === -1)
                    recent.push(value.toLowerCase())
            }
        }
        if (recent.length === 0 && validHex(customAccent))
            recent.push(customAccent.toLowerCase())

        var barBg = data.barBg
        if (barBg !== "default" && barBg !== "theme")
            barBg = "default"

        // 4 kiểu bar: old (bar cũ của user), island (mẫu 1), utility (mẫu 2),
        // style4 (thanh mảnh kiểu monolith).
        var barPreset = data.barPreset
        if (barPreset !== "old" && barPreset !== "island"
                && barPreset !== "utility" && barPreset !== "style4")
            barPreset = "old"

        var barHeight = parseInt(data.barHeight)
        if (isNaN(barHeight) || barHeight < 22 || barHeight > 64)
            barHeight = 0

        var style4Frame = data.style4Frame
        if (style4Frame !== "on" && style4Frame !== "off")
            style4Frame = "on"
        var style4Icons = parseInt(data.style4Icons)
        if (isNaN(style4Icons) || style4Icons < 12 || style4Icons > 22)
            style4Icons = 16
        var style4Workspace = data.style4Workspace
        if (style4Workspace !== "knob" && style4Workspace !== "button")
            style4Workspace = "button"

        return {
            "schema": 2,
            "mode": mode,
            "theme": themeId,
            "lastTheme": lastTheme,
            "accent": fallbackAccent,
            "accentSeed": accentSeed,
            "themeAccents": themeAccents,
            "wallpaper": typeof data.wallpaper === "string" ? data.wallpaper : "",
            "palette": Array.isArray(data.palette) ? data.palette : [],
            "accentWallpaper": typeof data.accentWallpaper === "string" ? data.accentWallpaper : "",
            "customAccent": customAccent,
            "recentAccents": recent,
            "barBg": barBg,
            "barHeight": barHeight,
            "barPreset": barPreset,
            "style4Frame": style4Frame,
            "style4Icons": style4Icons,
            "style4Workspace": style4Workspace,
            "style": "expressive"
        }
    }

    function reloadCatalog() {
        var parsed = null
        try {
            parsed = JSON.parse(catalogFile.text() || "{}")
        } catch (e) {
            parsed = null
        }
        catalogState = (parsed && typeof parsed === "object") ? parsed : ({})
        refreshState()
    }

    function reloadState() {
        var parsed = null
        try {
            parsed = JSON.parse(themeFile.text() || "{}")
        } catch (e) {
            parsed = null
        }
        rawState = (parsed && typeof parsed === "object") ? parsed : ({})
        refreshState()
    }

    function refreshState() {
        themeState = normalizeState(rawState)
    }

    // --- State đã chuẩn hoá ---
    readonly property string mode: themeState.mode || "theme"
    readonly property string themeId: themeState.theme || "gruvbox"
    readonly property string lastTheme: themeState.lastTheme || "gruvbox"
    readonly property string activeThemeId: mode === "theme" ? themeId : "gruvbox"
    readonly property bool catppuccinActive: activeThemeId.indexOf("catppuccin-") === 0
    readonly property string flavorKeyActive: flavorKey(activeThemeId)
    readonly property var activeFlavor: catppuccinActive ? flavorFor(activeThemeId) : null

    readonly property color accent: validHex(themeState.accent) ? themeState.accent : "#5fb3a1"
    readonly property string accentSeed: validHex(themeState.accentSeed)
        ? themeState.accentSeed
        : (validHex(themeState.accent) ? themeState.accent : "#5fb3a1")
    readonly property var themeAccents: themeState.themeAccents || defaultThemeAccents()
    readonly property string customAccent: validHex(themeState.customAccent)
        ? themeState.customAccent
        : "#588cb2"
    readonly property var recentAccents: Array.isArray(themeState.recentAccents)
        ? themeState.recentAccents
        : []
    readonly property var palette: Array.isArray(themeState.palette) ? themeState.palette : []
    readonly property string wallpaper: typeof themeState.wallpaper === "string" ? themeState.wallpaper : ""
    readonly property string barBgMode: themeState.barBg === "theme" ? "theme" : "default"
    readonly property string barPresetMode: themeState.barPreset || "old"
    // Chỉ còn 1 bộ giao diện (expressive) + 1 Control Center duy nhất.
    readonly property string styleMode: "expressive"
    readonly property bool expressiveStyle: true

    // Tương thích tên cũ dùng ở vài component.
    readonly property bool pickerMode: mode === "wallpaper"

    // Chưa chỉnh (0): bar cũ / Island 40px, Utility 34px, Style 4 mảnh 24px.
    readonly property int defaultBarH: barPresetMode === "utility"
        ? 34
        : (barPresetMode === "style4" ? 24 : 40)

    // barHeight trong state cho phép chỉnh 22–64px từ Settings → Kiểu bar.
    readonly property int barHeightSetting: {
        var v = themeState.barHeight
        return (typeof v === "number" && v >= 22 && v <= 64)
            ? Math.round(v) : defaultBarH
    }
    readonly property int barH: barHeightSetting
    readonly property int ear: Math.max(12, Math.round(barH / 2))
    readonly property int barBottomRadius: Math.round(barH / 2)

    // Tuỳ chọn riêng cho Style 4: khung bo, cỡ icon, kiểu workspace.
    readonly property bool style4FrameOn: themeState.style4Frame !== "off"
    readonly property int style4IconSize: {
        var v = parseInt(themeState.style4Icons)
        return (v >= 12 && v <= 22) ? v : 16
    }
    readonly property string style4WorkspaceMode: themeState.style4Workspace === "knob"
        ? "knob" : "button"

    // --- Bảng màu ---
    // Chế độ "đen mặc định" (#000000): nền đen thuần, card xám than trung tính,
    // chữ kem; accent + các màu chức năng vẫn lấy theo theme đang dùng.
    readonly property bool blackMode: barBgMode === "default"
    readonly property color blackBg: "#000000"
    readonly property color blackSoft: "#121212"
    readonly property color blackHover: "#1d1d1d"
    readonly property color blackBorder: "#2b2b2b"
    readonly property color blackFg: "#f0e9dc"
    readonly property color blackMuted: "#9c958a"

    readonly property var gruvboxColors: ({
        "base": "#1d2021",
        "soft": "#282828",
        "hover": "#32302f",
        "border": "#504945",
        "text": "#ebdbb2",
        "muted": "#a89984",
        "green": "#76a88b",
        "blue": "#7da6b8",
        "yellow": "#d89b52",
        "peach": "#e07a3f",
        "red": "#ea5443",
        "mauve": "#c4849a"
    })

    // Trộn 2 màu (cả hai phải là kiểu color, không phải chuỗi hex).
    function mixColor(first, second, amount) {
        var t = Math.max(0, Math.min(1, amount))
        return Qt.rgba(
            first.r * (1 - t) + second.r * t,
            first.g * (1 - t) + second.g * t,
            first.b * (1 - t) + second.b * t,
            1)
    }

    // --- Palette gốc (style "Của mình") ---
    // Base thật của theme đang chọn (không phụ thuộc barBg default/theme).
    readonly property color themeBaseBg: catppuccinActive && activeFlavor
        ? activeFlavor.colors.base
        : gruvboxColors.base
    readonly property color classicBg: blackMode ? blackBg : themeBaseBg
    readonly property color classicSoft: blackMode
        ? blackSoft
        : (catppuccinActive && activeFlavor
            ? activeFlavor.colors.surface0
            : gruvboxColors.soft)
    readonly property color classicHover: blackMode
        ? blackHover
        : (catppuccinActive && activeFlavor
            ? activeFlavor.colors.surface1
            : gruvboxColors.hover)
    readonly property color classicBorder: blackMode
        ? blackBorder
        : (catppuccinActive && activeFlavor
            ? activeFlavor.colors.surface2
            : gruvboxColors.border)
    readonly property color classicFg: blackMode
        ? blackFg
        : (catppuccinActive && activeFlavor
            ? activeFlavor.colors.text
            : gruvboxColors.text)
    readonly property color classicMuted: blackMode
        ? blackMuted
        : (catppuccinActive && activeFlavor
            ? activeFlavor.colors.subtext1
            : gruvboxColors.muted)

    readonly property bool lightSurface: (classicBg.r * 0.299
        + classicBg.g * 0.587 + classicBg.b * 0.114) > 0.55

    // Màu chữ/icon đặt trên một nền màu bất kỳ (đủ tương phản).
    function onColor(fill) {
        return (fill.r * 0.2126 + fill.g * 0.7152 + fill.b * 0.0722) > 0.42
            ? "#101214"
            : "#ffffff"
    }
    readonly property color onAccent: onColor(accent)

    // Nền dùng chung cho Bar + Control Center + Launcher (và OSD):
    // - "default": classic đen thuần #000000; expressive giữ navy video.
    // - "theme": base của theme đang chọn (expressive nền sáng dùng tông nhạt như colBg).
    function shellBgFor(mode) {
        if (mode === "theme") {
            if (!expressiveStyle)
                return themeBaseBg
            var lum = themeBaseBg.r * 0.299 + themeBaseBg.g * 0.587
                + themeBaseBg.b * 0.114
            return lum > 0.55
                ? mixColor(themeBaseBg, Qt.rgba(1, 1, 1, 1), 0.35)
                : themeBaseBg
        }
        return expressiveStyle ? "#080f15" : blackBg
    }
    readonly property color shellBg: shellBgFor(barBgMode)

    // --- Màu theo style ---
    // "Của mình": giữ nguyên token như trước.
    // "Giống video": panel xanh-đen, card xám-xanh nổi nhẹ, well tối cho
    // các ô icon / segmented control, accent chỉ dùng cho phần đang chọn.
    readonly property bool expressiveDark: expressiveStyle && !lightSurface
    // Nền panel + đảo bar của style video: 1 màu duy nhất để morph không lệch màu.
    readonly property color expPanelBg: shellBg
    readonly property color colBg: !expressiveStyle
        ? classicBg
        : (lightSurface
            ? mixColor(classicBg, Qt.rgba(1, 1, 1, 1), 0.35)
            : "#0f1117")
    // Nền khung bar: dùng chung token với CC + Launcher.
    readonly property color barBg: shellBg
    readonly property color colSoft: !expressiveStyle
        ? classicSoft
        : (lightSurface
            ? mixColor(mixColor(classicBg, Qt.rgba(1, 1, 1, 1), 0.52), accent, 0.05)
            : "#191d27")
    readonly property color colHover: !expressiveStyle
        ? classicHover
        : (lightSurface
            ? mixColor(mixColor(classicBg, Qt.rgba(1, 1, 1, 1), 0.74), accent, 0.10)
            : "#242a37")
    readonly property color colBorder: !expressiveStyle
        ? classicBorder
        : (lightSurface
            ? mixColor(classicBg, accent, 0.22)
            : Qt.rgba(1, 1, 1, 0.09))
    // Well tối bên trong card (lưới icon, segmented control, track…).
    readonly property color colWell: !expressiveStyle
        ? classicBg
        : (lightSurface
            ? mixColor(classicBg, Qt.rgba(0, 0, 0, 1), 0.05)
            : "#0a0c11")
    // Bề mặt nổi hơn card một bậc (pill tắt, tile nghỉ).
    readonly property color colRaised: !expressiveStyle
        ? classicHover
        : (lightSurface
            ? mixColor(mixColor(classicBg, Qt.rgba(1, 1, 1, 1), 0.78), accent, 0.12)
            : "#202533")
    // Tab/đoạn đang chọn kiểu video: accent pha trắng thành pale-blue.
    readonly property color colAccentSoft: expressiveStyle
        ? mixColor(accent, Qt.rgba(1, 1, 1, 1), 0.34)
        : mixColor(classicSoft, accent, 0.22)
    readonly property color onAccentSoft: onColor(colAccentSoft)
    // Bộ accent dùng chung cho Control Center + Launcher + QuickToggle:
    // fill = accent y hệt pill active trên bar; chip = accent pha nền tối.
    readonly property color expAccentFill: accent
    readonly property color expAccentInk: onAccent
    readonly property color expAccentChip: mixColor(colWell, accent, 0.34)
    readonly property color colFg: classicFg
    readonly property color colMuted: classicMuted
    readonly property color colTeal: accent
    readonly property color colSage: catppuccinActive && activeFlavor
        ? activeFlavor.colors.green
        : gruvboxColors.green
    readonly property color colBlue: catppuccinActive && activeFlavor
        ? activeFlavor.colors.blue
        : gruvboxColors.blue
    readonly property color colAmber: catppuccinActive && activeFlavor
        ? activeFlavor.colors.yellow
        : gruvboxColors.yellow
    readonly property color colOrange: catppuccinActive && activeFlavor
        ? activeFlavor.colors.peach
        : gruvboxColors.peach
    readonly property color colRed: catppuccinActive && activeFlavor
        ? activeFlavor.colors.red
        : gruvboxColors.red
    readonly property color colPurple: catppuccinActive && activeFlavor
        ? activeFlavor.colors.mauve
        : gruvboxColors.mauve

    readonly property string fontFamily: "Roboto Flex"

    // --- Token hình học dùng chung ---
    // Classic giữ đúng số cũ; expressive bám bo góc panel/card của video.
    readonly property int radiusXs: expressiveStyle ? 8 : 5
    readonly property int radiusSm: expressiveStyle ? 12 : 6
    readonly property int radiusChip: expressiveStyle ? 14 : 7
    readonly property int radiusInner: expressiveStyle ? 12 : 8
    readonly property int radiusTab: expressiveStyle ? 12 : 9
    readonly property int radiusMd: expressiveStyle ? 18 : 10
    readonly property int radiusCard: expressiveStyle ? 20 : 12
    readonly property int radiusLg: expressiveStyle ? 24 : 16
    readonly property int radiusXl: expressiveStyle ? 32 : 20
    readonly property int radiusDock: expressiveStyle ? 24 : 14
    readonly property int borderW: expressiveStyle ? 0 : 1
    readonly property int gapSm: 6
    readonly property int gapMd: expressiveStyle ? 12 : 10
    readonly property int gapLg: expressiveStyle ? 16 : 14

    // --- Panel ---
    readonly property int panelW: 400
    readonly property int notifPanelW: 380
    readonly property int ccPanelW: 760
    readonly property int panelPad: expressiveStyle ? 18 : 14
    readonly property int panelMaxH: 620

    // --- Cỡ chữ ---
    readonly property int fsXs: 10
    readonly property int fsSm: 11
    readonly property int fsMd: 12
    readonly property int fsLg: 13
}
