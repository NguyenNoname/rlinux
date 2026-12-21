import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "../shared"
import "../theme"

// Menu Cài đặt riêng (tách khỏi ThemeMenu — menu màu sắc).
// Chứa: phong cách giao diện, nền bar, ngôn ngữ, lối tắt màu sắc/hình nền,
// không làm phiền + xoá thông báo, và các nút nguồn.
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

    readonly property string scriptPath: Quickshell.shellDir + "/scripts/bar-theme.py"

    // Panel cố định kích thước để nội dung không giật khi đổi style / ngôn ngữ.
    readonly property int panelW: Math.min(540, (screen ? screen.width : 1920) - 48)
    readonly property int panelH: Math.max(460, Math.min(720, (screen ? screen.height : 1080) - theme.barH - 56))
    readonly property bool exp: theme.expressiveStyle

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

    readonly property string summary: root.themeLabel + " · " + root.accentHex
        + " · " + (root.exp ? root.theme.tr("styleExpressive") : root.theme.tr("styleClassic"))

    readonly property string confirmPower: root.controlCenter
        ? root.controlCenter.confirmPowerAction
        : ""

    function open() {
        if (controlCenter)
            controlCenter.close()
        if (themeMenu)
            themeMenu.close()
        errorText = ""
        isOpen = true
        contentFlick.contentY = 0
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
    }

    function close() {
        isOpen = false
    }

    function toggle() {
        if (isOpen)
            close()
        else
            open()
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

    function setStyle(mode) {
        if (busy || (mode !== "classic" && mode !== "expressive"))
            return
        if (root.theme.styleMode === mode)
            return
        runCtl(["set-style", mode])
    }

    function toggleStyle() {
        setStyle(root.theme.styleMode === "expressive" ? "classic" : "expressive")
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
        function close(): void { root.close() }
        function setLanguage(code: string): void { root.setLanguage(code) }
        function toggleLanguage(): void { root.toggleLanguage() }
        function setStyle(mode: string): void { root.setStyle(mode) }
        function toggleStyle(): void { root.toggleStyle() }
        function setBarBg(mode: string): void { root.setBarBg(mode) }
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
        }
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
            height: root.panelH
            radius: root.theme.radiusLg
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

            Column {
                id: layout
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                // ── Header ─────────────────────────────────────────────
                Item {
                    id: headerRow
                    width: parent.width
                    height: 40

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9

                        Rectangle {
                            width: 36
                            height: 36
                            radius: root.exp ? width / 2 : 9
                            color: root.exp
                                ? root.theme.accent
                                : Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                    root.theme.accent.b, 0.14)
                            border.width: root.exp ? 0 : 1
                            border.color: Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                root.theme.accent.b, 0.40)

                            Text {
                                anchors.centerIn: parent
                                text: "󰒓"
                                color: root.exp ? root.theme.onAccent : root.theme.accent
                                font.family: root.theme.fontFamily
                                font.pixelSize: 15
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: root.theme.tr("settings")
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsLg
                                font.bold: true
                            }

                            Text {
                                text: root.theme.tr("settingsSubtitle")
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsXs
                            }
                        }
                    }

                    Rectangle {
                        width: root.exp ? 28 : 26
                        height: root.exp ? 28 : 26
                        radius: root.exp ? width / 2 : 7
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        color: closeArea.containsMouse ? root.theme.colHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: ""
                            color: closeArea.containsMouse
                                ? root.theme.colFg
                                : root.theme.colMuted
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

                // ── Status (luôn giữ 16px để layout không nhảy) ─────────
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

                // ── Nội dung cuộn, panel cố định chiều cao ─────────────
                Item {
                    id: viewport
                    width: parent.width
                    height: layout.height - headerRow.height - statusRow.height
                        - separator.height - footerRow.height - layout.spacing * 4
                    clip: true

                    Flickable {
                        id: contentFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: settingsColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: settingsColumn
                            width: contentFlick.width - 8
                            spacing: 10

                            // ── Giao diện ──────────────────────────────
                            Text {
                                text: root.theme.tr("sectionAppearance")
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1
                            }

                            StylePicker {
                                width: parent.width
                                theme: root.theme
                                current: root.theme.styleMode
                                onPicked: function(mode) { root.setStyle(mode) }
                            }

                            BarBgPicker {
                                width: parent.width
                                theme: root.theme
                                current: root.theme.barBgMode
                                onPicked: function(mode) { root.setBarBg(mode) }
                            }

                            // ── Ngôn ngữ ───────────────────────────────
                            Item {
                                width: parent.width
                                height: 12

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.theme.tr("sectionLanguage")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 1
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
                                height: root.exp ? 46 : 38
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

                            // ── Màu sắc & hình nền ─────────────────────
                            Item {
                                width: parent.width
                                height: 12

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.theme.tr("sectionColors")
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 1
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.left: parent.left
                                    anchors.leftMargin: 190
                                    anchors.verticalCenter: parent.verticalCenter
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideRight
                                    text: root.theme.tr("colorsHint")
                                    color: root.theme.colMuted
                                    opacity: 0.72
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 8
                                }
                            }

                            Row {
                                width: parent.width
                                spacing: 8

                                // Mở ThemeMenu (màu sắc / theme / accent)
                                Rectangle {
                                    width: (parent.width - 8) / 2
                                    height: 66
                                    radius: root.exp ? 22 : root.theme.radiusMd
                                    color: colorsArea.containsMouse
                                        ? root.theme.colHover
                                        : root.theme.colSoft
                                    border.width: root.exp ? 0 : 1
                                    border.color: root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    Rectangle {
                                        id: colorsChip
                                        x: 10
                                        width: 34
                                        height: 34
                                        radius: root.exp ? 17 : 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: root.exp
                                            ? root.theme.accent
                                            : Qt.rgba(root.theme.accent.r,
                                                root.theme.accent.g,
                                                root.theme.accent.b, 0.16)

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰏘"
                                            color: root.exp
                                                ? root.theme.onAccent
                                                : root.theme.accent
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 14
                                        }
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: colorsChip.x + colorsChip.width + 9
                                        width: parent.width - x - 10
                                        spacing: 1

                                        Text {
                                            width: parent.width
                                            elide: Text.ElideRight
                                            text: root.theme.tr("colorsTheme")
                                            color: root.theme.colFg
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsSm
                                            font.bold: true
                                        }

                                        Text {
                                            width: parent.width
                                            elide: Text.ElideRight
                                            text: root.themeLabel + " · " + root.accentHex
                                            color: root.theme.colMuted
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 8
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

                                // Mở bảng chọn hình nền
                                Rectangle {
                                    width: (parent.width - 8) / 2
                                    height: 66
                                    radius: root.exp ? 22 : root.theme.radiusMd
                                    color: wallpaperArea.containsMouse
                                        ? root.theme.colHover
                                        : root.theme.colSoft
                                    border.width: root.exp ? 0 : 1
                                    border.color: root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    Rectangle {
                                        id: wallpaperChip
                                        x: 10
                                        width: 34
                                        height: 34
                                        radius: root.exp ? 17 : 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: root.exp
                                            ? root.theme.accent
                                            : Qt.rgba(root.theme.accent.r,
                                                root.theme.accent.g,
                                                root.theme.accent.b, 0.16)

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰸉"
                                            color: root.exp
                                                ? root.theme.onAccent
                                                : root.theme.accent
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 14
                                        }
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: wallpaperChip.x + wallpaperChip.width + 9
                                        width: parent.width - x - 10
                                        spacing: 1

                                        Text {
                                            width: parent.width
                                            elide: Text.ElideRight
                                            text: root.theme.tr("tabWallpaper")
                                            color: root.theme.colFg
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsSm
                                            font.bold: true
                                        }

                                        Text {
                                            width: parent.width
                                            elide: Text.ElideRight
                                            text: root.wallpaperName
                                            color: root.theme.colMuted
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 8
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

                            // ── Thông báo ──────────────────────────────
                            Text {
                                text: root.theme.tr("sectionNotifications")
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1
                            }

                            Rectangle {
                                id: dndCard

                                readonly property bool isOn: root.notifManager
                                    ? root.notifManager.dndOn
                                    : false
                                readonly property int count: root.notifManager
                                    ? root.notifManager.count
                                    : 0
                                readonly property color ink: isOn && root.exp
                                    ? root.theme.onColor(root.theme.accent)
                                    : root.theme.colFg

                                width: parent.width
                                height: 46
                                radius: root.exp ? height / 2 : root.theme.radiusMd
                                color: isOn
                                    ? (root.exp ? root.theme.accent : root.theme.colHover)
                                    : root.theme.colSoft
                                border.width: root.exp ? 0 : 1
                                border.color: !root.exp && isOn
                                    ? root.theme.accent
                                    : root.theme.colBorder

                                Behavior on color { ColorAnimation { duration: 140 } }

                                Rectangle {
                                    id: dndChip
                                    x: 8
                                    width: root.exp ? 30 : 24
                                    height: width
                                    radius: width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: root.exp
                                        ? (root.notifManager && root.notifManager.dndOn
                                            ? root.theme.onColor(root.theme.accent)
                                            : root.theme.colBg)
                                        : root.theme.colBg

                                    Text {
                                        anchors.centerIn: parent
                                        text: dndCard.isOn ? "󰂛" : "󰂚"
                                        color: dndCard.isOn
                                            ? root.theme.accent
                                            : (root.exp ? dndCard.ink : root.theme.colMuted)
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.exp ? 14 : 12
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: dndChip.x + dndChip.width + (root.exp ? 10 : 8)
                                    width: clearPill.visible
                                        ? clearPill.x - x - 8
                                        : parent.width - x - 12
                                    spacing: 0

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: root.theme.tr("dndLong")
                                        color: dndCard.ink
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.exp ? root.theme.fsMd : root.theme.fsSm
                                        font.bold: true
                                    }

                                    Text {
                                        text: dndCard.isOn
                                            ? root.theme.tr("on")
                                            : root.theme.tr("off")
                                        color: dndCard.ink
                                        opacity: dndCard.isOn ? 0.72 : 0.6
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 8
                                    }
                                }

                                // Nút xoá thông báo
                                Rectangle {
                                    id: clearPill
                                    visible: dndCard.count > 0
                                    z: 2
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: clearRow.implicitWidth + 18
                                    height: 28
                                    radius: root.exp ? height / 2 : 7
                                    color: root.exp && dndCard.isOn
                                        ? Qt.rgba(dndCard.ink.r, dndCard.ink.g,
                                            dndCard.ink.b, clearArea.containsMouse ? 0.24 : 0.15)
                                        : (clearArea.containsMouse
                                            ? root.theme.colHover
                                            : root.theme.colBg)
                                    border.width: root.exp ? 0 : 1
                                    border.color: root.theme.colBorder

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Row {
                                        id: clearRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "󰂛"
                                            color: dndCard.ink
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 11
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: root.theme.tr("clear") + " (" + dndCard.count + ")"
                                            color: dndCard.ink
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: root.theme.fsXs
                                            font.bold: true
                                        }
                                    }

                                    MouseArea {
                                        id: clearArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.notifManager)
                                                root.notifManager.clearAll()
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.notifManager)
                                            root.notifManager.dndOn = !root.notifManager.dndOn
                                    }
                                }
                            }

                            // ── Hệ thống ───────────────────────────────
                            Text {
                                text: root.theme.tr("sectionSystem")
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1
                            }

                            Row {
                                id: powerRow
                                width: parent.width
                                spacing: 8

                                Repeater {
                                    model: [
                                        { "key": "lock", "icon": "", "labelKey": "lock", "danger": false },
                                        { "key": "suspend", "icon": "", "labelKey": "suspend", "danger": false },
                                        { "key": "logout", "icon": "", "labelKey": "logout", "danger": false },
                                        { "key": "reboot", "icon": "", "labelKey": "reboot", "danger": true },
                                        { "key": "shutdown", "icon": "", "labelKey": "shutdown", "danger": true }
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData

                                        readonly property bool armed: modelData.danger === true
                                            && root.confirmPower === modelData.key
                                        readonly property bool hovered: powerArea.containsMouse

                                        width: (powerRow.width - 32) / 5
                                        height: 58
                                        radius: root.exp ? 18 : root.theme.radiusChip
                                        color: armed
                                            ? root.theme.colRed
                                            : (hovered ? root.theme.colHover : root.theme.colSoft)
                                        border.width: root.exp ? 0 : 1
                                        border.color: root.theme.colBorder

                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        Column {
                                            anchors.centerIn: parent
                                            width: parent.width - 8
                                            spacing: 3

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.icon
                                                color: armed
                                                    ? root.theme.onColor(root.theme.colRed)
                                                    : root.theme.colFg
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 16
                                            }

                                            Text {
                                                width: parent.width
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: armed
                                                    ? root.theme.tr("confirm")
                                                    : root.theme.tr(modelData.labelKey)
                                                color: armed
                                                    ? root.theme.onColor(root.theme.colRed)
                                                    : root.theme.colMuted
                                                font.family: root.theme.fontFamily
                                                font.pixelSize: 8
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

                            Item {
                                width: parent.width
                                height: 14

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: root.confirmPower === "reboot"
                                        ? root.theme.tr("confirmReboot")
                                        : (root.confirmPower === "shutdown"
                                            ? root.theme.tr("confirmShutdown")
                                            : root.theme.tr("powerHint"))
                                    color: root.confirmPower !== ""
                                        ? root.theme.colRed
                                        : root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: root.confirmPower !== ""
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

                // ── Footer ─────────────────────────────────────────────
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
                            width: footerRow.width - 44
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
                        text: "Esc"
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }
    }
}
