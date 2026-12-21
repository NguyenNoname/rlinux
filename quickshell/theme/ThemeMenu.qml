import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

PanelWindow {
    id: root

    required property var theme
    property var controlCenter: null
    property var wallpaperPicker: null
    property var settingsMenu: null

    property bool isOpen: false
    property string tab: "themes"
    property bool busy: false
    property string errorText: ""
    property string hexDraft: ""
    property string pickedColor: ""
    property string pickerTab: "themes"
    property string customDraft: ""
    property bool syncPickerOnExit: false

    readonly property string scriptPath: Quickshell.shellDir + "/scripts/bar-theme.py"

    // Panel cố định kích thước để nội dung đổi tab / đổi màu không làm menu giật.
    readonly property int panelW: Math.min(470, (screen ? screen.width : 1920) - 48)
    readonly property int panelH: Math.max(430, Math.min(700, (screen ? screen.height : 1080) - theme.barH - 56))
    readonly property var flavorIds: [
        "catppuccin-latte",
        "catppuccin-frappe",
        "catppuccin-macchiato",
        "catppuccin-mocha"
    ]
    readonly property var tabKeys: ["themes", "wallpaper", "custom"]
    readonly property var tabLabels: [
        root.theme.tr("tabThemes"),
        root.theme.tr("tabWallpaper"),
        root.theme.tr("tabCustom")
    ]

    // Accent Gruvbox: 21 màu, tất cả đạt tương phản ≥ 4.5:1 trên nền #1d2021.
    readonly property var gruvboxAccents: [
        { "key": "teal", "label": "Teal", "hex": "#5fb3a1", "onBase": "#5fb3a1" },
        { "key": "aqua", "label": "Aqua", "hex": "#8ec07c", "onBase": "#8ec07c" },
        { "key": "green", "label": "Green", "hex": "#b8bb26", "onBase": "#b8bb26" },
        { "key": "olive", "label": "Olive", "hex": "#98971a", "onBase": "#98971a" },
        { "key": "moss", "label": "Moss", "hex": "#a9b665", "onBase": "#a9b665" },
        { "key": "yellow", "label": "Yellow", "hex": "#fabd2f", "onBase": "#fabd2f" },
        { "key": "gold", "label": "Gold", "hex": "#d79921", "onBase": "#d79921" },
        { "key": "orange", "label": "Orange", "hex": "#fe8019", "onBase": "#fe8019" },
        { "key": "amber", "label": "Amber", "hex": "#e78a4e", "onBase": "#e78a4e" },
        { "key": "red", "label": "Red", "hex": "#fb4934", "onBase": "#fb4934" },
        { "key": "coral", "label": "Coral", "hex": "#ea6962", "onBase": "#ea6962" },
        { "key": "crimson", "label": "Crimson", "hex": "#e06c75", "onBase": "#e06c75" },
        { "key": "purple", "label": "Purple", "hex": "#d3869b", "onBase": "#d3869b" },
        { "key": "mauve", "label": "Mauve", "hex": "#d5a2b0", "onBase": "#d5a2b0" },
        { "key": "rose", "label": "Rose", "hex": "#e08e9e", "onBase": "#e08e9e" },
        { "key": "lavender", "label": "Lavender", "hex": "#c9a7d6", "onBase": "#c9a7d6" },
        { "key": "violet", "label": "Violet", "hex": "#b8a1d9", "onBase": "#b8a1d9" },
        { "key": "blue", "label": "Blue", "hex": "#83a598", "onBase": "#83a598" },
        { "key": "slate", "label": "Slate", "hex": "#7daea3", "onBase": "#7daea3" },
        { "key": "sand", "label": "Sand", "hex": "#d5c4a1", "onBase": "#d5c4a1" },
        { "key": "terracotta", "label": "Terracotta", "hex": "#c49c84", "onBase": "#c49c84" }
    ]

    readonly property bool gruvboxAccentCustom: {
        if (root.selectedThemeId !== "gruvbox")
            return false
        var seed = String(root.theme.accentSeed).toLowerCase()
        for (var i = 0; i < root.gruvboxAccents.length; i++) {
            if (root.gruvboxAccents[i].hex === seed)
                return false
        }
        return true
    }

    readonly property string wallpaperName: {
        var path = root.theme.wallpaper
        if (path === "")
            return root.theme.tr("noWallpaper")
        var parts = path.split("/")
        return parts[parts.length - 1]
    }

    readonly property string selectedThemeId: root.theme.mode === "theme"
        ? root.theme.themeId
        : "gruvbox"

    readonly property var currentAccents: accentsFor(root.selectedThemeId)

    function capitalize(value) {
        return value.length > 0 ? value.charAt(0).toUpperCase() + value.substring(1) : value
    }

    function themeLabel(themeId) {
        if (!themeId || themeId === "gruvbox")
            return "Gruvbox"
        var key = themeId.indexOf("catppuccin-") === 0
            ? themeId.substring("catppuccin-".length)
            : ""
        var flavor = root.theme.flavors[key]
        return flavor ? ("Catppuccin " + flavor.name) : "Catppuccin"
    }

    function accentsFor(themeId) {
        if (typeof themeId !== "string")
            return []
        if (themeId === "gruvbox")
            return root.gruvboxAccents
        if (themeId.indexOf("catppuccin-") !== 0)
            return []
        var key = themeId.substring("catppuccin-".length)
        var flavor = root.theme.flavors[key]
        if (!flavor || !flavor.accents)
            return []
        var order = root.theme.accentOrder
        var result = []
        for (var i = 0; i < order.length; i++) {
            var accent = flavor.accents[order[i]]
            if (accent)
                result.push({
                    "key": order[i],
                    "label": capitalize(order[i]),
                    "hex": accent.hex,
                    "onBase": accent.onBase || accent.hex
                })
        }
        return result
    }

    function rememberedAccent(themeId) {
        var seed = root.theme.themeAccents[themeId]
        if (!seed)
            seed = root.theme.defaultAccentFor(themeId)
        return root.theme.resolveSeed(seed, themeId)
    }

    function accentName(themeId, seed) {
        var list = accentsFor(themeId)
        var value = String(seed).toLowerCase()
        for (var i = 0; i < list.length; i++) {
            if (list[i].hex.toLowerCase() === value
                    || list[i].onBase.toLowerCase() === value)
                return list[i].label
        }
        return "Custom"
    }

    readonly property string summary: {
        if (root.theme.mode === "wallpaper")
            return root.theme.tr("tabWallpaper") + " · "
                + String(root.theme.accent).toUpperCase()
        if (root.theme.mode === "custom")
            return root.theme.tr("tabCustom") + " · "
                + String(root.theme.accent).toUpperCase()
        if (root.theme.themeId === "gruvbox") {
            var name = accentName("gruvbox", root.theme.accentSeed)
            return name === "Custom"
                ? "Gruvbox · " + String(root.theme.accent).toUpperCase()
                : "Gruvbox · " + name
        }
        return themeLabel(root.theme.themeId) + " · "
            + accentName(root.theme.themeId, root.theme.accentSeed)
    }

    function tabForMode() {
        if (root.theme.mode === "wallpaper")
            return "wallpaper"
        if (root.theme.mode === "custom")
            return "custom"
        return "themes"
    }

    function open() {
        if (controlCenter)
            controlCenter.close()
        if (settingsMenu)
            settingsMenu.close()
        errorText = ""
        hexDraft = ""
        customDraft = root.theme.customAccent
        tab = tabForMode()
        contentFlick.contentY = 0
        isOpen = true
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    }

    function close() {
        isOpen = false
        hexInput.focus = false
        customHexInput.focus = false
    }

    function toggle() {
        if (isOpen)
            close()
        else
            open()
    }

    function switchTab(key) {
        tab = key
        errorText = ""
        hexDraft = ""
        contentFlick.contentY = 0
        if (key === "custom") {
            customDraft = root.theme.customAccent
            hsvPicker.loadHex(root.theme.customAccent)
        }
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    }

    function runCtl(args) {
        if (ctl.running)
            return
        errorText = ""
        busy = true
        ctl.exec(["python3", scriptPath].concat(args))
    }

    function validInput(value) {
        var match = /^#?([0-9a-fA-F]{6})$/.exec(value.trim())
        return match ? ("#" + match[1].toLowerCase()) : ""
    }

    function applyAccentToTab(tabKey, value) {
        var color = validInput(value)
        if (!color) {
            errorText = root.theme.tr("invalidHex")
            return
        }
        if (tabKey === "themes")
            runCtl(["set-theme-accent", color])
        else if (tabKey === "wallpaper")
            runCtl(["set-wallpaper-accent", color])
        else {
            customDraft = color
            hsvPicker.loadHex(color)
            runCtl(["set-custom-accent", color])
        }
    }

    function applyHex() {
        var value = root.validInput(root.hexDraft)
        if (!value) {
            root.errorText = root.theme.tr("invalidHex")
            return
        }
        root.hexDraft = ""
        root.applyAccentToTab(root.tab, value)
    }

    function selectTheme(themeId) {
        if (busy)
            return
        tab = "themes"
        runCtl(["set-theme", themeId])
    }

    function selectThemeAccent(hex) {
        if (busy)
            return
        runCtl(["set-theme-accent", hex])
    }

    function selectWallpaperAccent(hex) {
        if (busy)
            return
        runCtl(["set-wallpaper-accent", hex])
    }

    function selectCustomAccent(hex) {
        customDraft = String(hex).toLowerCase()
        hsvPicker.loadHex(customDraft)
        if (busy)
            return
        runCtl(["set-custom-accent", customDraft])
    }

    function autoWallpaper() {
        tab = "wallpaper"
        runCtl(["auto"])
    }

    function openSettings() {
        close()
        if (settingsMenu)
            settingsMenu.open()
    }

    function openWallpaperPicker() {
        close()
        if (wallpaperPicker)
            wallpaperPicker.open()
    }

    function customFromWallpaper() {
        if (busy)
            return
        tab = "custom"
        syncPickerOnExit = true
        runCtl(["custom-from-wallpaper"])
    }

    function startPicker() {
        if (picker.running)
            return
        pickerTab = tab
        close()
        pickedColor = ""
        picker.running = true
    }

    function fileUrl(path) {
        return path !== "" ? "file://" + path.replace(/ /g, "%20") : ""
    }

    // Cửa sổ được map sẵn để animation trồi lên chạy được ngay từ frame đầu;
    // khi đóng, mask rỗng nên mọi click xuyên qua bình thường.
    visible: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-theme-menu"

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
        target: "theme"

        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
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
            if (root.syncPickerOnExit) {
                root.syncPickerOnExit = false
                root.customDraft = root.theme.customAccent
                hsvPicker.loadHex(root.theme.customAccent)
            }
            if (exitCode !== 0 && root.errorText === "")
                root.errorText = root.theme.tr("themeLoadError")
        }
    }

    Process {
        id: picker
        command: ["sh", "-c", "sleep 0.25; hyprpicker"]

        stdout: SplitParser {
            onRead: function(line) {
                var value = line.trim()
                if (/^#?[0-9a-fA-F]{6}$/.test(value))
                    root.pickedColor = value
            }
        }

        onExited: function(exitCode, exitStatus) {
            var value = root.pickedColor
            root.pickedColor = ""
            root.open()
            root.tab = root.pickerTab
            if (value !== "")
                root.applyAccentToTab(root.pickerTab, value)
        }
    }

    Timer {
        id: customTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (ctl.running) {
                restart()
                return
            }
            var value = root.validInput(root.customDraft)
            if (value === "")
                return
            if (root.theme.mode === "custom"
                    && root.theme.accentSeed.toLowerCase() === value.toLowerCase())
                return
            root.runCtl(["set-custom-accent", value])
        }
    }

    // Nuốt phím Esc khi menu mở. TextInput tự xử lý Esc khi đang focus.
    Item {
        id: keyCatcher
        width: 0
        height: 0
        focus: true
        Keys.onEscapePressed: root.close()
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_G && (event.modifiers & Qt.MetaModifier)) {
                root.close()
                event.accepted = true
            }
        }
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

    // Khung trồi xuống giống Control Center: chiều cao mở dần, nội dung
    // trượt lên nhẹ và bị cắt ở mép trên.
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
            height: root.panelH
            radius: root.theme.radiusLg
            color: root.theme.colBg
            border.width: root.theme.expressiveStyle ? 0 : 1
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

            Column {
                id: layout
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                // ── Header ────────────────────────────────────────────────
                Item {
                    id: headerRow
                    width: parent.width
                    height: 40

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9

                        Rectangle {
                            width: root.theme.expressiveStyle ? 36 : 32
                            height: root.theme.expressiveStyle ? 36 : 32
                            radius: root.theme.expressiveStyle ? width / 2 : 9
                            color: root.theme.expressiveStyle
                                ? root.theme.accent
                                : Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                    root.theme.accent.b, 0.14)
                            border.width: root.theme.expressiveStyle ? 0 : 1
                            border.color: Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                root.theme.accent.b, 0.40)

                            Text {
                                anchors.centerIn: parent
                                text: "󰏘"
                                color: root.theme.expressiveStyle
                                    ? root.theme.onAccent
                                    : root.theme.accent
                                font.family: root.theme.fontFamily
                                font.pixelSize: 15
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: root.theme.tr("barTheme")
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsLg
                                font.bold: true
                            }

                            Text {
                                width: 248
                                elide: Text.ElideRight
                                text: root.summary
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsXs
                            }
                        }
                    }

                    // Nút mở menu Cài đặt riêng (style, nền bar, ngôn ngữ, nguồn).
                    Rectangle {
                        width: root.theme.expressiveStyle ? 28 : 26
                        height: root.theme.expressiveStyle ? 28 : 26
                        radius: root.theme.expressiveStyle ? width / 2 : 7
                        anchors.right: parent.right
                        anchors.rightMargin: 34
                        anchors.verticalCenter: parent.verticalCenter
                        color: settingsArea.containsMouse ? root.theme.colHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            color: settingsArea.containsMouse
                                ? root.theme.colFg
                                : root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: settingsArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openSettings()
                        }
                    }

                    Rectangle {
                        width: root.theme.expressiveStyle ? 28 : 26
                        height: root.theme.expressiveStyle ? 28 : 26
                        radius: root.theme.expressiveStyle ? width / 2 : 7
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        color: closeArea.containsMouse ? root.theme.colHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: ""
                            color: closeArea.containsMouse ? root.theme.colFg : root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.close()
                        }
                    }
                }

                // ── Tabs ──────────────────────────────────────────────────
                Rectangle {
                    id: tabsBar
                    width: parent.width
                    height: root.theme.expressiveStyle ? 42 : 36
                    radius: root.theme.expressiveStyle ? height / 2 : 10
                    color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colSoft
                    border.width: root.theme.expressiveStyle ? 0 : 1
                    border.color: root.theme.colBorder

                    Row {
                        anchors.fill: parent
                        anchors.margins: root.theme.expressiveStyle ? 4 : 3
                        spacing: 3

                        Repeater {
                            model: root.tabKeys

                            delegate: Rectangle {
                                required property string modelData
                                required property int index

                                readonly property bool active: root.tab === modelData

                                width: (parent.width - 6) / 3
                                height: parent.height
                                radius: root.theme.expressiveStyle ? height / 2 : 7
                                color: active
                                    ? (root.theme.expressiveStyle
                                        ? root.theme.colAccentSoft
                                        : Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                            root.theme.accent.b, 0.16))
                                    : "transparent"
                                border.width: active && !root.theme.expressiveStyle ? 1 : 0
                                border.color: active
                                    ? Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                        root.theme.accent.b, 0.55)
                                    : "transparent"

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.tabLabels[index]
                                    color: active
                                        ? (root.theme.expressiveStyle
                                            ? root.theme.onAccentSoft
                                            : root.theme.colFg)
                                        : root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                    font.bold: active
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.switchTab(modelData)
                                }
                            }
                        }
                    }
                }

                // ── Status: luôn giữ đúng 16px để không đẩy layout ────────
                Item {
                    id: statusRow
                    width: parent.width
                    height: 16

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        visible: root.busy

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: root.theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.theme.tr("working")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsXs
                        }
                    }

                    Text {
                        visible: !root.busy && root.errorText !== ""
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: root.errorText
                        color: root.theme.colRed
                        font.family: root.theme.fontFamily
                        font.pixelSize: root.theme.fsXs
                    }
                }

                // ── Nội dung cuộn, panel cố định chiều cao ────────────────
                Item {
                    id: viewport
                    width: parent.width
                    height: layout.height - headerRow.height - tabsBar.height
                        - statusRow.height - separator.height - footerRow.height
                        - layout.spacing * 5
                    clip: true

                    Flickable {
                        id: contentFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: tabColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: tabColumn
                            width: contentFlick.width
                            spacing: 10

                // ── Themes ────────────────────────────────────────────────
                Item {
                    width: parent.width
                    visible: root.tab === "themes"
                    height: visible ? themesColumn.implicitHeight : 0

                    Column {
                        id: themesColumn
                        width: parent.width
                        spacing: 10

                        Text {
                            text: "GRUVBOX"
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1
                        }

                        Rectangle {
                            id: gruvboxCard

                            readonly property bool selected: root.selectedThemeId === "gruvbox"

                            width: parent.width
                            height: 72
                            radius: root.theme.radiusMd
                            color: selected
                                ? (root.theme.expressiveStyle
                                    ? root.theme.mixColor(root.theme.colSoft, root.theme.accent, 0.18)
                                    : root.theme.colHover)
                                : root.theme.colSoft
                            border.width: root.theme.expressiveStyle ? (selected ? 2 : 0) : 1
                            border.color: selected ? root.theme.accent : root.theme.colBorder

                            Behavior on color { ColorAnimation { duration: 130 } }

                            Row {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 10

                                ThemePreviewBar {
                                    width: 124
                                    compact: true
                                    theme: root.theme
                                    bgColor: root.theme.gruvboxColors.base
                                    softColor: root.theme.gruvboxColors.soft
                                    fgColor: root.theme.gruvboxColors.text
                                    mutedColor: root.theme.gruvboxColors.muted
                                    borderColor: root.theme.gruvboxColors.border
                                    accentColor: root.rememberedAccent("gruvbox")
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Column {
                                    width: parent.width - 124 - 10 - 26 - 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4

                                    Text {
                                        text: "Gruvbox"
                                        color: root.theme.colFg
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.theme.fsMd
                                        font.bold: true
                                    }

                                    Text {
                                        text: root.theme.tr("gruvboxWarm")
                                        color: root.theme.colMuted
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.theme.fsXs
                                    }

                                    Row {
                                        spacing: 4

                                        Repeater {
                                            model: ["#1d2021", "#504945", "#ebdbb2",
                                                String(root.rememberedAccent("gruvbox"))]

                                            delegate: Rectangle {
                                                required property string modelData
                                                width: 8
                                                height: 8
                                                radius: 2
                                                color: modelData
                                                border.width: 1
                                                border.color: root.theme.colBorder
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: gruvboxCard.selected ? root.theme.accent : "transparent"
                                    border.width: 1
                                    border.color: gruvboxCard.selected
                                        ? root.theme.accent
                                        : root.theme.colBorder

                                    Text {
                                        anchors.centerIn: parent
                                        visible: gruvboxCard.selected
                                        text: "✓"
                                        color: root.theme.expressiveStyle
                                            ? root.theme.onAccent
                                            : root.theme.colBg
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectTheme("gruvbox")
                            }
                        }

                        Text {
                            text: "CATPPUCCIN"
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1
                        }

                        Grid {
                            width: parent.width
                            columns: 2
                            columnSpacing: 8
                            rowSpacing: 8

                            Repeater {
                                model: root.flavorIds

                                delegate: Rectangle {
                                    id: flavorCard

                                    required property string modelData

                                    readonly property string key: modelData.substring("catppuccin-".length)
                                    readonly property var flavor: root.theme.flavors[key]
                                    readonly property var colors: flavor ? flavor.colors : ({})
                                    readonly property bool selected: root.selectedThemeId === modelData
                                    readonly property color remembered: root.rememberedAccent(modelData)

                                    width: (parent.width - 8) / 2
                                    height: 88
                                    radius: root.theme.radiusMd
                                    color: selected
                                        ? (root.theme.expressiveStyle
                                            ? root.theme.mixColor(root.theme.colSoft, remembered, 0.18)
                                            : Qt.rgba(remembered.r, remembered.g, remembered.b, 0.12))
                                        : root.theme.colSoft
                                    border.width: root.theme.expressiveStyle ? (selected ? 2 : 0) : 1
                                    border.color: selected
                                        ? (root.theme.expressiveStyle ? root.theme.accent : remembered)
                                        : root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 9
                                        spacing: 5

                                        Item {
                                            width: parent.width
                                            height: 15

                                            Text {
                                                anchors.left: parent.left
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: flavor ? flavor.name : "Catppuccin"
                                                color: root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: root.theme.fsSm
                                                font.bold: true
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: flavorCard.selected
                                                text: "✓"
                                                color: flavorCard.remembered
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }

                                        ThemePreviewBar {
                                            width: parent.width
                                            compact: true
                                            theme: root.theme
                                            bgColor: flavorCard.colors.base || root.theme.colBg
                                            softColor: flavorCard.colors.surface1 || root.theme.colSoft
                                            fgColor: flavorCard.colors.text || root.theme.colFg
                                            mutedColor: flavorCard.colors.subtext1 || root.theme.colMuted
                                            borderColor: flavorCard.colors.surface2 || root.theme.colBorder
                                            accentColor: flavorCard.remembered
                                        }

                                        Row {
                                            spacing: 4

                                            Repeater {
                                                model: [
                                                    flavorCard.colors.base || "#1d2021",
                                                    flavorCard.colors.surface2 || "#504945",
                                                    flavorCard.colors.text || "#ebdbb2",
                                                    String(flavorCard.remembered),
                                                    flavorCard.colors.blue || "#7da6b8"
                                                ]

                                                delegate: Rectangle {
                                                    required property string modelData
                                                    width: 8
                                                    height: 8
                                                    radius: 2
                                                    color: modelData
                                                    border.width: 1
                                                    border.color: root.theme.colBorder
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectTheme(modelData)
                                    }
                                }
                            }
                        }

                        // Phần advanced chỉ mở khi đang ở chế độ theme. Chọn
                        // một theme xong là khu chọn màu trượt ra ngay bên dưới.
                        Item {
                            width: parent.width
                            visible: root.theme.mode === "theme"
                            height: visible ? advancedColumn.implicitHeight : 0
                            clip: true

                            Column {
                                id: advancedColumn
                                width: parent.width
                                spacing: 8

                                Rectangle {
                                    width: parent.width
                                    height: 1
                                    color: root.theme.colBorder
                                    opacity: 0.55
                                }

                                Item {
                                    width: parent.width
                                    height: 16

                                    Text {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.currentAccents.length > 0
                                            ? root.theme.tr("accentCount", root.currentAccents.length)
                                            : root.theme.tr("accent")
                                        color: root.theme.colMuted
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 9
                                        font.bold: true
                                        font.letterSpacing: 1
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.accentName(root.selectedThemeId, root.theme.accentSeed)
                                            + " · " + String(root.theme.accent).toUpperCase()
                                        color: root.theme.accent
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.theme.fsXs
                                    }
                                }

                                Grid {
                                    visible: root.currentAccents.length > 0
                                    width: parent.width
                                    columns: 7
                                    rowSpacing: 2
                                    columnSpacing: 0

                                    Repeater {
                                        model: root.currentAccents

                                        delegate: Item {
                                            required property var modelData

                                            readonly property bool selected:
                                                String(root.theme.accentSeed).toLowerCase()
                                                    === modelData.hex.toLowerCase()

                                            width: parent.width / 7
                                            height: 32

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 20
                                                height: 20
                                                radius: 10
                                                color: modelData.onBase
                                                border.width: selected ? 2 : 1
                                                border.color: selected
                                                    ? root.theme.colFg
                                                    : Qt.rgba(root.theme.colFg.r, root.theme.colFg.g,
                                                        root.theme.colFg.b, 0.18)

                                                Behavior on border.width { NumberAnimation { duration: 100 } }

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    visible: selected
                                                    width: 6
                                                    height: 6
                                                    radius: 3
                                                    color: root.theme.colBg
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.selectThemeAccent(modelData.hex)
                                            }
                                        }
                                    }
                                }

                                Row {
                                    visible: root.currentAccents.length > 0
                                    width: parent.width
                                    spacing: 8

                                    Rectangle {
                                        width: parent.width - 66
                                        height: 30
                                        radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                        color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colSoft
                                        border.width: 1
                                        border.color: hexInput.activeFocus
                                            ? root.theme.accent
                                            : root.theme.colBorder

                                        TextInput {
                                            id: hexInput
                                            anchors.fill: parent
                                            anchors.leftMargin: 9
                                            anchors.rightMargin: 9
                                            verticalAlignment: TextInput.AlignVCenter
                                            color: root.theme.colFg
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsXs
                                            selectByMouse: true
                                            text: root.hexDraft
                                            onTextEdited: root.hexDraft = text
                                            validator: RegularExpressionValidator {
                                                regularExpression: /^#?[0-9a-fA-F]{0,6}$/
                                            }
                                            Keys.onReturnPressed: root.applyHex()
                                            Keys.onEscapePressed: root.close()
                                        }

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: 10
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: root.theme.tr("hexAccent")
                                            color: root.theme.colMuted
                                            opacity: 0.6
                                            visible: hexInput.text.length === 0
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsXs
                                        }
                                    }

                                    Rectangle {
                                        width: 56
                                        height: 30
                                        radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                        color: root.theme.expressiveStyle
                                            ? (applyArea.containsMouse
                                                ? root.theme.mixColor(root.theme.colAccentSoft,
                                                    Qt.rgba(1, 1, 1, 1), 0.14)
                                                : root.theme.colAccentSoft)
                                            : (applyArea.containsMouse
                                                ? root.theme.colHover
                                                : root.theme.colSoft)
                                        border.width: root.theme.expressiveStyle ? 0 : 1
                                        border.color: root.theme.colBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.theme.tr("apply")
                                            color: root.theme.expressiveStyle
                                                ? root.theme.onAccentSoft
                                                : root.theme.colFg
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsXs
                                            font.bold: root.theme.expressiveStyle
                                        }

                                        MouseArea {
                                            id: applyArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.applyHex()
                                        }
                                    }
                                }

                                Row {
                                    visible: root.selectedThemeId === "gruvbox"
                                    width: parent.width
                                    spacing: 8

                                    Text {
                                        width: parent.width - (resetChip.visible ? 94 : 0)
                                        text: root.theme.tr("gruvboxAccentHint")
                                        color: root.theme.colMuted
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 9
                                        wrapMode: Text.WordWrap
                                    }

                                    Rectangle {
                                        id: resetChip
                                        visible: root.gruvboxAccentCustom
                                        width: 86
                                        height: 28
                                        radius: root.theme.radiusChip
                                        color: resetArea.containsMouse
                                            ? root.theme.colHover
                                            : root.theme.colSoft
                                        border.width: 1
                                        border.color: root.theme.colBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.theme.tr("accentReset")
                                            color: root.theme.colFg
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsXs
                                        }

                                        MouseArea {
                                            id: resetArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectThemeAccent("#5fb3a1")
                                        }
                                    }
                                }

                                Text {
                                    readonly property var selectedAccent:
                                        root.currentAccents.length > 0
                                            ? root.currentAccents.find(function(item) {
                                                return item.hex.toLowerCase()
                                                    === String(root.theme.accentSeed).toLowerCase()
                                            })
                                            : null

                                    visible: selectedAccent !== undefined && selectedAccent !== null
                                        && selectedAccent.onBase.toLowerCase()
                                            !== selectedAccent.hex.toLowerCase()
                                    width: parent.width
                                    text: (selectedAccent === undefined || selectedAccent === null)
                                        ? ""
                                        : root.theme.tr("contrastNote",
                                            root.theme.flavorKeyActive === "latte"
                                                ? root.theme.tr("light")
                                                : root.theme.tr("dark"),
                                            selectedAccent.hex)
                                            + " → " + selectedAccent.onBase
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        ThemePreviewBar {
                            width: parent.width
                            theme: root.theme
                        }
                    }
                }

                // ── Wallpaper ─────────────────────────────────────────────
                Item {
                    width: parent.width
                    visible: root.tab === "wallpaper"
                    height: visible ? wallpaperColumn.implicitHeight : 0

                    Column {
                        id: wallpaperColumn
                        width: parent.width
                        spacing: 10

                        Rectangle {
                            width: parent.width
                            height: 132
                            radius: root.theme.radiusMd
                            color: root.theme.colSoft
                            clip: true

                            Image {
                                id: wallpaperImage
                                anchors.fill: parent
                                source: root.fileUrl(root.theme.wallpaper)
                                sourceSize.width: 816
                                sourceSize.height: 264
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰸉"
                                visible: wallpaperImage.status !== Image.Ready
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 28
                            }

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.08) }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.62) }
                                }
                            }

                            Rectangle {
                                x: 9
                                y: 9
                                width: Math.min(parent.width - 18, wallpaperNameText.implicitWidth + 16)
                                height: 22
                                radius: root.theme.expressiveStyle ? height / 2 : 6
                                color: Qt.rgba(0, 0, 0, 0.5)

                                Text {
                                    id: wallpaperNameText
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideMiddle
                                    text: root.wallpaperName
                                    color: "#f5f5f5"
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }
                            }

                            Row {
                                visible: root.theme.palette.length > 0
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                anchors.bottomMargin: 9
                                spacing: 4

                                Repeater {
                                    model: root.theme.palette

                                    delegate: Rectangle {
                                        required property string modelData

                                        readonly property int count: Math.max(1, root.theme.palette.length)
                                        readonly property bool selected:
                                            String(root.theme.accentSeed).toLowerCase()
                                                === modelData.toLowerCase()

                                        width: (parent.width - (count - 1) * 4) / count
                                        height: 18
                                        radius: root.theme.expressiveStyle ? height / 2 : 5
                                        color: modelData
                                        border.width: selected ? 2 : 1
                                        border.color: selected ? "#ffffff" : Qt.rgba(0, 0, 0, 0.25)

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectWallpaperAccent(modelData)
                                        }
                                    }
                                }
                            }
                        }

                        // Mở overlay chọn hình nền (theme/WallpaperPicker.qml).
                        Rectangle {
                            width: parent.width
                            height: 32
                            radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                            color: root.theme.expressiveStyle
                                ? (changeWallpaperArea.containsMouse
                                    ? root.theme.mixColor(root.theme.colAccentSoft,
                                        Qt.rgba(1, 1, 1, 1), 0.14)
                                    : root.theme.colAccentSoft)
                                : (changeWallpaperArea.containsMouse
                                    ? root.theme.colHover
                                    : root.theme.colSoft)
                            border.width: root.theme.expressiveStyle ? 0 : 1
                            border.color: root.theme.colBorder

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "󰸉"
                                    color: root.theme.expressiveStyle
                                        ? root.theme.onAccentSoft
                                        : root.theme.colTeal
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.theme.tr("wallpaperChoose")
                                    color: root.theme.expressiveStyle
                                        ? root.theme.onAccentSoft
                                        : root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    font.bold: root.theme.expressiveStyle
                                }
                            }

                            MouseArea {
                                id: changeWallpaperArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openWallpaperPicker()
                            }
                        }

                        Text {
                            visible: root.theme.palette.length === 0
                            width: parent.width
                            text: root.theme.tr("paletteEmpty")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsXs
                            wrapMode: Text.WordWrap
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: 24
                                height: 24
                                radius: root.theme.radiusChip
                                color: root.theme.accent
                                border.width: 1
                                border.color: root.theme.colBorder
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Column {
                                width: parent.width - 24 - 124 - 16
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1

                                Text {
                                    text: String(root.theme.accent).toUpperCase()
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsMd
                                    font.bold: true
                                }

                                Text {
                                    text: root.theme.tr("accentFromWallpaper")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            Rectangle {
                                width: 58
                                height: 28
                                radius: root.theme.radiusChip
                                color: autoArea.containsMouse ? root.theme.colHover : root.theme.colSoft
                                border.width: 1
                                border.color: root.theme.colBorder
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: "Auto"
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }

                                MouseArea {
                                    id: autoArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.autoWallpaper()
                                }
                            }

                            Rectangle {
                                width: 58
                                height: 28
                                radius: root.theme.radiusChip
                                color: pickArea.containsMouse ? root.theme.colHover : root.theme.colSoft
                                border.width: 1
                                border.color: root.theme.colBorder
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("pick")
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }

                                MouseArea {
                                    id: pickArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.startPicker()
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: parent.width - 66
                                height: 32
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colSoft
                                border.width: 1
                                border.color: wallpaperHex.activeFocus
                                    ? root.theme.accent
                                    : root.theme.colBorder

                                TextInput {
                                    id: wallpaperHex
                                    anchors.fill: parent
                                    anchors.leftMargin: 9
                                    anchors.rightMargin: 9
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    selectByMouse: true
                                    text: root.hexDraft
                                    onTextEdited: root.hexDraft = text
                                    validator: RegularExpressionValidator {
                                        regularExpression: /^#?[0-9a-fA-F]{0,6}$/
                                    }
                                    Keys.onReturnPressed: root.applyHex()
                                    Keys.onEscapePressed: root.close()
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "#c49c84"
                                    color: root.theme.colMuted
                                    opacity: 0.6
                                    visible: wallpaperHex.text.length === 0
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }
                            }

                            Rectangle {
                                width: 56
                                height: 32
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle
                                    ? (wallpaperApply.containsMouse
                                        ? root.theme.mixColor(root.theme.colAccentSoft,
                                            Qt.rgba(1, 1, 1, 1), 0.14)
                                        : root.theme.colAccentSoft)
                                    : (wallpaperApply.containsMouse
                                        ? root.theme.colHover
                                        : root.theme.colSoft)
                                border.width: root.theme.expressiveStyle ? 0 : 1
                                border.color: root.theme.colBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("apply")
                                    color: root.theme.expressiveStyle
                                        ? root.theme.onAccentSoft
                                        : root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    font.bold: root.theme.expressiveStyle
                                }

                                MouseArea {
                                    id: wallpaperApply
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyHex()
                                }
                            }
                        }

                        Text {
                            text: root.theme.tr("wallpaperSurfaces")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                        }

                        ThemePreviewBar {
                            width: parent.width
                            theme: root.theme
                        }
                    }
                }

                // ── Custom ────────────────────────────────────────────────
                Item {
                    width: parent.width
                    visible: root.tab === "custom"
                    height: visible ? customColumn.implicitHeight : 0

                    Column {
                        id: customColumn
                        width: parent.width
                        spacing: 10

                        Text {
                            text: root.theme.tr("customColor")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1
                        }

                        HsvPicker {
                            id: hsvPicker
                            width: parent.width
                            theme: root.theme
                            initialHex: root.theme.customAccent
                            onColorPicked: function(hex) {
                                root.customDraft = hex
                                customTimer.restart()
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: 24
                                height: 24
                                radius: root.theme.radiusChip
                                color: root.customDraft !== "" ? root.customDraft : root.theme.accent
                                border.width: 1
                                border.color: root.theme.colBorder
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: String(root.customDraft !== ""
                                    ? root.customDraft
                                    : root.theme.accent).toUpperCase()
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsMd
                                font.bold: true
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "H " + Math.round(hsvPicker.hue * 360) + "°"
                                    + " · S " + Math.round(hsvPicker.sat * 100)
                                    + " · V " + Math.round(hsvPicker.val * 100)
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 9
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: parent.width - 66
                                height: 32
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle ? root.theme.colWell : root.theme.colSoft
                                border.width: 1
                                border.color: customHexInput.activeFocus
                                    ? root.theme.accent
                                    : root.theme.colBorder

                                TextInput {
                                    id: customHexInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 9
                                    anchors.rightMargin: 9
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    selectByMouse: true
                                    text: root.hexDraft
                                    onTextEdited: root.hexDraft = text
                                    validator: RegularExpressionValidator {
                                        regularExpression: /^#?[0-9a-fA-F]{0,6}$/
                                    }
                                    Keys.onReturnPressed: root.applyHex()
                                    Keys.onEscapePressed: root.close()
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "#588cb2"
                                    color: root.theme.colMuted
                                    opacity: 0.6
                                    visible: customHexInput.text.length === 0
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }
                            }

                            Rectangle {
                                width: 56
                                height: 32
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle
                                    ? (customApply.containsMouse
                                        ? root.theme.mixColor(root.theme.colAccentSoft,
                                            Qt.rgba(1, 1, 1, 1), 0.14)
                                        : root.theme.colAccentSoft)
                                    : (customApply.containsMouse
                                        ? root.theme.colHover
                                        : root.theme.colSoft)
                                border.width: root.theme.expressiveStyle ? 0 : 1
                                border.color: root.theme.colBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("apply")
                                    color: root.theme.expressiveStyle
                                        ? root.theme.onAccentSoft
                                        : root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    font.bold: root.theme.expressiveStyle
                                }

                                MouseArea {
                                    id: customApply
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyHex()
                                }
                            }
                        }

                        Text {
                            visible: root.theme.recentAccents.length > 0
                            text: root.theme.tr("recent")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1
                        }

                        Row {
                            visible: root.theme.recentAccents.length > 0
                            width: parent.width
                            spacing: 7

                            Repeater {
                                model: root.theme.recentAccents

                                delegate: Rectangle {
                                    required property string modelData
                                    width: 24
                                    height: 24
                                    radius: root.theme.radiusChip
                                    color: modelData
                                    border.width: String(root.theme.accentSeed).toLowerCase()
                                        === modelData.toLowerCase() ? 2 : 1
                                    border.color: String(root.theme.accentSeed).toLowerCase()
                                        === modelData.toLowerCase()
                                        ? root.theme.colFg
                                        : root.theme.colBorder

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectCustomAccent(modelData)
                                    }
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                width: (parent.width - 8) / 2
                                height: 30
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle
                                    ? (customAuto.containsMouse ? root.theme.colHover : root.theme.colRaised)
                                    : (customAuto.containsMouse ? root.theme.colHover : root.theme.colSoft)
                                border.width: root.theme.expressiveStyle ? 0 : 1
                                border.color: root.theme.colBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("fromWallpaper")
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                }

                                MouseArea {
                                    id: customAuto
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.customFromWallpaper()
                                }
                            }

                            Rectangle {
                                width: (parent.width - 8) / 2
                                height: 30
                                radius: root.theme.expressiveStyle ? height / 2 : root.theme.radiusChip
                                color: root.theme.expressiveStyle
                                    ? (customPick.containsMouse
                                        ? root.theme.mixColor(root.theme.colAccentSoft,
                                            Qt.rgba(1, 1, 1, 1), 0.14)
                                        : root.theme.colAccentSoft)
                                    : (customPick.containsMouse ? root.theme.colHover : root.theme.colSoft)
                                border.width: root.theme.expressiveStyle ? 0 : 1
                                border.color: root.theme.colBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("pickOnScreen")
                                    color: root.theme.expressiveStyle
                                        ? root.theme.onAccentSoft
                                        : root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsXs
                                    font.bold: root.theme.expressiveStyle
                                }

                                MouseArea {
                                    id: customPick
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.startPicker()
                                }
                            }
                        }

                        Text {
                            text: root.theme.tr("customSurfaces")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                        }

                        ThemePreviewBar {
                            width: parent.width
                            theme: root.theme
                        }
                    }
                }

                        } // tabColumn
                    } // Flickable

                    // Thanh cuộn mảnh, chỉ hiện khi nội dung dài hơn viewport.
                    Rectangle {
                        visible: contentFlick.contentHeight > contentFlick.height + 1
                        width: 3
                        radius: 1.5
                        color: root.theme.colBorder
                        x: viewport.width - 5
                        y: contentFlick.visibleArea.yPosition * viewport.height
                        height: Math.max(24,
                            contentFlick.visibleArea.heightRatio * viewport.height)
                    }
                } // viewport

                // ── Footer ────────────────────────────────────────────────
                Rectangle {
                    id: separator
                    width: parent.width
                    height: 1
                    color: root.theme.colBorder
                    opacity: 0.55
                }

                Item {
                    id: footerRow
                    width: parent.width
                    height: 18

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: root.theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            width: footerRow.width - 96
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.summary
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Super+G · Esc"
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }
    }
}
