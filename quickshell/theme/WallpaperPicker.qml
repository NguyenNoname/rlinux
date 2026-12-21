import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

// Overlay chọn hình nền. Đổi ảnh qua scripts/set-wallpaper.sh
// (awww + trích palette), dùng chung token/i18n với ThemeMenu.
PanelWindow {
    id: root

    required property var theme

    property bool isOpen: false
    property string searchQuery: ""
    property int selectedIndex: 0
    property var wallpapers: []
    property bool scanning: false
    property bool applying: false
    property string errorText: ""

    readonly property string wallpaperDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string listScript: Quickshell.shellDir + "/scripts/list-wallpapers.sh"
    readonly property string setScript: Quickshell.shellDir + "/scripts/set-wallpaper.sh"

    readonly property int screenW: root.screen ? root.screen.width : 1920
    readonly property int screenH: root.screen ? root.screen.height : 1080
    readonly property int cardW: Math.max(680, Math.min(1040, screenW - 80))
    readonly property int cardH: Math.max(500, Math.min(680, screenH - 100))
    readonly property int leftW: Math.max(280, Math.min(340, Math.round(cardW * 0.34)))

    readonly property var filtered: {
        var q = root.searchQuery.trim().toLowerCase()
        if (q === "")
            return root.wallpapers
        return root.wallpapers.filter(function (path) {
            return root.fileName(path).toLowerCase().indexOf(q) !== -1
        })
    }

    readonly property string selectedPath: {
        if (root.selectedIndex < 0 || root.selectedIndex >= root.filtered.length)
            return ""
        return root.filtered[root.selectedIndex]
    }

    // Số cột grid, dùng luôn cho điều hướng bằng phím.
    readonly property int columns: Math.max(2, Math.floor(grid.width / 156))
    readonly property color accentFill: Qt.rgba(theme.accent.r, theme.accent.g,
        theme.accent.b, 0.16)
    // Chữ trên nền accent: tự chọn sáng/tối theo độ sáng của accent.
    readonly property color onAccent: (0.299 * theme.accent.r
        + 0.587 * theme.accent.g + 0.114 * theme.accent.b) > 0.55
        ? "#161616"
        : "#f5f5f5"

    readonly property string statusText: {
        if (root.errorText !== "")
            return root.errorText
        if (root.applying)
            return root.theme.tr("wallpaperApplying")
        if (root.scanning)
            return root.theme.tr("working")
        if (root.theme.wallpaper !== "")
            return root.fileName(root.theme.wallpaper)
        return root.theme.tr("noWallpaper")
    }

    function fileName(path) {
        if (!path || path === "")
            return ""
        var parts = String(path).split("/")
        return parts[parts.length - 1]
    }

    function fileUrl(path) {
        if (!path || path === "")
            return ""
        return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
    }

    function rescan() {
        if (listProc.running)
            return
        errorText = ""
        listProc.buffer = []
        listProc.running = true
    }

    function selectCurrent() {
        var current = root.theme.wallpaper
        var list = root.filtered
        var index = -1
        for (var i = 0; i < list.length; i++) {
            if (list[i] === current) {
                index = i
                break
            }
        }
        root.selectedIndex = index >= 0 ? index : 0
        if (index >= 0)
            Qt.callLater(function () { grid.positionViewAtIndex(index, GridView.Contain) })
    }

    function open() {
        if (root.isOpen)
            return
        root.isOpen = true
        searchInput.text = ""
        root.searchQuery = ""
        root.selectedIndex = 0
        root.errorText = ""
        root.selectCurrent()
        root.rescan()
        Qt.callLater(function () { searchInput.forceActiveFocus() })
    }

    function close() {
        root.isOpen = false
        searchInput.focus = false
    }

    function toggle() {
        if (root.isOpen)
            root.close()
        else
            root.open()
    }

    function moveSelection(dx, dy) {
        if (root.filtered.length === 0)
            return
        var next = root.selectedIndex
        if (dx !== 0)
            next += dx
        if (dy !== 0)
            next += dy * root.columns
        next = Math.max(0, Math.min(root.filtered.length - 1, next))
        root.selectedIndex = next
        grid.positionViewAtIndex(next, GridView.Contain)
    }

    function applyPath(path) {
        if (!path || path === "" || root.applying)
            return
        root.errorText = ""
        root.applying = true
        applyProc.exec(["bash", root.setScript, path])
    }

    function applyRandom() {
        if (root.wallpapers.length === 0) {
            root.rescan()
            return
        }
        var pool = root.wallpapers.filter(function (path) {
            return path !== root.theme.wallpaper
        })
        var list = pool.length > 0 ? pool : root.wallpapers
        root.applyPath(list[Math.floor(Math.random() * list.length)])
    }

    onFilteredChanged: {
        root.selectedIndex = 0
        if (grid.contentY > 0)
            grid.positionViewAtBeginning()
    }

    Component.onCompleted: root.rescan()

    // ── Cửa sổ ────────────────────────────────────────────────────────────
    visible: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.isOpen
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-wallpaper"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusiveZone: -1
    color: "transparent"

    mask: Region {
        item: root.isOpen ? maskCover : null
    }

    Item {
        id: maskCover
        anchors.fill: parent
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
        function random(): void { root.applyRandom() }
        function next(): void { root.open(); root.moveSelection(1, 0) }
        function prev(): void { root.open(); root.moveSelection(-1, 0) }
        function set(path: string): void { root.applyPath(path) }
    }

    Process {
        id: listProc

        property var buffer: []

        command: ["bash", root.listScript, root.wallpaperDir]

        stdout: SplitParser {
            onRead: function (line) {
                var value = line.trim()
                if (value !== "")
                    listProc.buffer.push(value)
            }
        }

        stderr: SplitParser {
            onRead: function (line) {
                var message = line.trim()
                if (message !== "")
                    root.errorText = message
            }
        }

        onStarted: {
            root.scanning = true
            listProc.buffer = []
        }

        onExited: function (exitCode, exitStatus) {
            root.scanning = false
            root.wallpapers = listProc.buffer
            listProc.buffer = []
            if (exitCode !== 0 && root.errorText === "")
                root.errorText = root.theme.tr("wallpaperError")
            root.selectCurrent()
        }
    }

    Process {
        id: applyProc

        stderr: SplitParser {
            onRead: function (line) {
                var message = line.trim()
                if (message !== "")
                    root.errorText = message
            }
        }

        onExited: function (exitCode, exitStatus) {
            root.applying = false
            if (exitCode === 0) {
                root.theme.reloadState()
                root.close()
            } else if (root.errorText === "") {
                root.errorText = root.theme.tr("wallpaperError")
            }
        }
    }

    // ── Nền mờ + panel ────────────────────────────────────────────────────
    Item {
        id: surface
        anchors.fill: parent
        visible: root.isOpen || opacity > 0.01
        opacity: root.isOpen ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 150 } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.35)

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
        }

        Rectangle {
            id: card

            width: root.cardW
            height: root.cardH
            anchors.centerIn: parent
            radius: root.theme.radiusLg
            color: root.theme.colBg
            border.width: root.theme.expressiveStyle ? 0 : 1
            border.color: root.theme.colBorder
            clip: true
            scale: root.isOpen ? 1 : 0.97

            Behavior on scale {
                NumberAnimation {
                    duration: 190
                    easing.type: Easing.OutCubic
                }
            }

            // Nuốt click vào nền panel để không bị backdrop đóng.
            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: layout
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // ── Header ────────────────────────────────────────────────
                Item {
                    id: headerRow
                    width: parent.width
                    height: 38

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Rectangle {
                            width: 34
                            height: 34
                            radius: root.theme.expressiveStyle ? width / 2 : 10
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.theme.expressiveStyle
                                ? root.theme.accent
                                : Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                    root.theme.accent.b, 0.14)
                            border.width: root.theme.expressiveStyle ? 0 : 1
                            border.color: Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                root.theme.accent.b, 0.40)

                            Text {
                                anchors.centerIn: parent
                                text: "󰸉"
                                color: root.theme.expressiveStyle
                                    ? root.theme.onAccent
                                    : root.theme.accent
                                font.family: root.theme.fontFamily
                                font.pixelSize: 16
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: root.theme.tr("wallpaperTitle")
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsLg
                                font.bold: true
                            }

                            Text {
                                width: Math.min(420, headerRow.width - 190)
                                elide: Text.ElideRight
                                text: root.theme.tr("wallpaperChoose") + "  ·  "
                                    + root.theme.tr("wallpaperCount", root.filtered.length)
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsXs
                            }
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Rectangle {
                            width: 28
                            height: 28
                            radius: root.theme.expressiveStyle ? width / 2 : 8
                            color: refreshArea.containsMouse
                                ? root.theme.colHover
                                : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "󰑓"
                                color: refreshArea.containsMouse
                                    ? root.theme.colFg
                                    : root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: refreshArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.rescan()
                                    searchInput.forceActiveFocus()
                                }
                            }
                        }

                        Rectangle {
                            width: 28
                            height: 28
                            radius: root.theme.expressiveStyle ? width / 2 : 8
                            color: closeArea.containsMouse
                                ? root.theme.colHover
                                : "transparent"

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
                }

                // ── Search ────────────────────────────────────────────────
                Rectangle {
                    id: searchBox
                    width: parent.width
                    height: 40
                    radius: root.theme.expressiveStyle ? height / 2 : 10
                    color: root.theme.colSoft
                    border.width: root.theme.expressiveStyle
                        ? (searchInput.activeFocus ? 2 : 0)
                        : 1
                    border.color: searchInput.activeFocus
                        ? root.theme.accent
                        : root.theme.colBorder

                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    Item {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12

                        Text {
                            id: searchIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰍉"
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsLg
                        }

                        TextInput {
                            id: searchInput
                            anchors.left: searchIcon.right
                            anchors.leftMargin: 8
                            anchors.right: clearBtn.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            height: parent.height
                            color: root.theme.colFg
                            selectionColor: root.accentFill
                            selectedTextColor: root.theme.colFg
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsMd
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true

                            onTextChanged: root.searchQuery = text + preeditText
                            onPreeditTextChanged: root.searchQuery = text + preeditText

                            Keys.onPressed: function (event) {
                                if (event.key === Qt.Key_Up) {
                                    root.moveSelection(0, -1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Down) {
                                    root.moveSelection(0, 1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Left
                                        && searchInput.text === "") {
                                    root.moveSelection(-1, 0)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Right
                                        && searchInput.text === "") {
                                    root.moveSelection(1, 0)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Return
                                        || event.key === Qt.Key_Enter) {
                                    if (searchInput.preeditText !== "") {
                                        event.accepted = false
                                        return
                                    }
                                    if (root.selectedPath !== "")
                                        root.applyPath(root.selectedPath)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    root.close()
                                    event.accepted = true
                                }
                            }
                        }

                        Text {
                            anchors.fill: searchInput
                            text: root.theme.tr("wallpaperSearch")
                            color: root.theme.colMuted
                            opacity: 0.6
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsMd
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text === ""
                                && searchInput.preeditText === ""
                        }

                        Rectangle {
                            id: clearBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18
                            height: 18
                            radius: 9
                            visible: searchInput.text !== ""
                                || searchInput.preeditText !== ""
                            color: clearArea.containsMouse
                                ? root.theme.colHover
                                : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 8
                            }

                            MouseArea {
                                id: clearArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = ""
                                    root.searchQuery = ""
                                    searchInput.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                // ── Nội dung: preview + grid ──────────────────────────────
                Row {
                    id: contentRow
                    width: parent.width
                    height: layout.height - headerRow.height - searchBox.height
                        - separator.height - footerRow.height - layout.spacing * 4
                    spacing: 14

                    // Cột preview
                    Column {
                        id: leftCol
                        width: root.leftW
                        height: parent.height
                        spacing: 10

                        Rectangle {
                            id: previewCard
                            width: parent.width
                            height: Math.round(width * 9 / 16)
                            radius: root.theme.radiusMd
                            color: root.theme.colSoft
                            border.width: root.theme.expressiveStyle ? 0 : 1
                            border.color: root.theme.colBorder
                            clip: true

                            Image {
                                id: previewImage
                                anchors.fill: parent
                                source: root.fileUrl(root.selectedPath)
                                sourceSize.width: 680
                                sourceSize.height: 382
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                                opacity: status === Image.Ready ? 1 : 0

                                Behavior on opacity { NumberAnimation { duration: 160 } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰸉"
                                visible: previewImage.status !== Image.Ready
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 28
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 54
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.72) }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                anchors.bottomMargin: 8
                                elide: Text.ElideMiddle
                                text: root.selectedPath !== ""
                                    ? root.fileName(root.selectedPath)
                                    : root.theme.tr("noWallpaper")
                                color: "#f5f5f5"
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsSm
                                font.bold: true
                            }

                            Rectangle {
                                visible: root.selectedPath !== ""
                                    && root.selectedPath === root.theme.wallpaper
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 9
                                width: currentBadgeText.implicitWidth + 14
                                height: 20
                                radius: root.theme.expressiveStyle ? height / 2 : 6
                                color: root.theme.accent

                                Text {
                                    id: currentBadgeText
                                    anchors.centerIn: parent
                                    text: root.theme.tr("wallpaperCurrent")
                                    color: root.onAccent
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                visible: root.applying
                                anchors.fill: parent
                                color: Qt.rgba(0, 0, 0, 0.5)

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("wallpaperApplying")
                                    color: "#f5f5f5"
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                    font.bold: true
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: 36
                            spacing: 8

                            Rectangle {
                                id: applyBtn
                                width: parent.width - randomBtn.width - parent.spacing
                                height: parent.height
                                radius: root.theme.expressiveStyle ? height / 2 : 9
                                color: root.applying
                                    ? root.theme.colSoft
                                    : root.theme.accent
                                border.width: root.applying ? 1 : 0
                                border.color: root.theme.colBorder
                                opacity: (root.selectedPath === "" || root.applying) ? 0.55 : 1

                                Behavior on color { ColorAnimation { duration: 130 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.applying
                                        ? root.theme.tr("wallpaperApplying")
                                        : root.theme.tr("apply")
                                    color: root.applying
                                        ? root.theme.colMuted
                                        : root.onAccent
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                    font.bold: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.selectedPath !== "" && !root.applying
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPath(root.selectedPath)
                                }
                            }

                            Rectangle {
                                id: randomBtn
                                width: 112
                                height: parent.height
                                radius: root.theme.expressiveStyle ? height / 2 : 9
                                color: randomArea.containsMouse
                                    ? root.theme.colHover
                                    : root.theme.colSoft
                                border.width: root.theme.expressiveStyle ? 0 : 1
                                border.color: root.theme.colBorder

                                Behavior on color { ColorAnimation { duration: 130 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.theme.tr("wallpaperRandom")
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                }

                                MouseArea {
                                    id: randomArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyRandom()
                                }
                            }
                        }

                        // Hình nền + palette đang dùng.
                        Rectangle {
                            width: parent.width
                            height: 60
                            radius: root.theme.radiusMd
                            color: root.theme.colSoft
                            border.width: root.theme.expressiveStyle ? 0 : 1
                            border.color: root.theme.colBorder

                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 2

                                Text {
                                    text: root.theme.tr("wallpaperCurrent").toUpperCase()
                                    color: root.theme.colMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 8
                                    font.bold: true
                                    font.letterSpacing: 1.1
                                }

                                Text {
                                    width: parent.width
                                    elide: Text.ElideMiddle
                                    text: root.theme.wallpaper !== ""
                                        ? root.fileName(root.theme.wallpaper)
                                        : root.theme.tr("noWallpaper")
                                    color: root.theme.colFg
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsSm
                                }

                                Row {
                                    visible: root.theme.palette.length > 0
                                    spacing: 4

                                    Repeater {
                                        model: root.theme.palette

                                        delegate: Rectangle {
                                            required property string modelData

                                            width: 16
                                            height: 5
                                            radius: 2.5
                                            color: modelData
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            width: 1
                            height: 1
                        }
                    }

                    // Grid thumbnail
                    Item {
                        id: gridWrap
                        width: parent.width - root.leftW - contentRow.spacing
                        height: parent.height

                        GridView {
                            id: grid
                            anchors.fill: parent
                            clip: true
                            cellWidth: width / root.columns
                            cellHeight: Math.round(cellWidth * 0.72)
                            cacheBuffer: 900
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.filtered
                            currentIndex: root.selectedIndex

                            delegate: Item {
                                id: cell

                                required property string modelData
                                required property int index

                                readonly property bool selected: root.selectedIndex === index
                                readonly property bool current: modelData === root.theme.wallpaper

                                width: grid.cellWidth
                                height: grid.cellHeight

                                Rectangle {
                                    id: cellCard
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    radius: root.theme.expressiveStyle ? 20 : 10
                                    color: cell.selected
                                        ? root.accentFill
                                        : (cellMouse.containsMouse
                                            ? root.theme.colHover
                                            : root.theme.colSoft)
                                    border.width: root.theme.expressiveStyle
                                        ? (cell.selected ? 2 : 0)
                                        : (cell.selected ? 2 : 1)
                                    border.color: cell.selected
                                        ? root.theme.accent
                                        : (cell.current
                                            ? Qt.rgba(root.theme.accent.r,
                                                root.theme.accent.g,
                                                root.theme.accent.b, 0.55)
                                            : root.theme.colBorder)
                                    clip: true
                                    scale: cellMouse.containsMouse && !cell.selected ? 1.02 : 1

                                    Behavior on color { ColorAnimation { duration: 110 } }
                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: 120
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Image {
                                        id: thumb
                                        anchors.fill: parent
                                        source: root.fileUrl(cell.modelData)
                                        sourceSize.width: 360
                                        sourceSize.height: 240
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                        cache: true
                                        opacity: status === Image.Ready ? 1 : 0

                                        Behavior on opacity {
                                            NumberAnimation { duration: 160 }
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: thumb.status !== Image.Ready
                                        text: "󰸉"
                                        color: root.theme.colMuted
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 20
                                    }

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: 32
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.75) }
                                        }
                                    }

                                    Text {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        anchors.bottomMargin: 6
                                        elide: Text.ElideMiddle
                                        text: root.fileName(cell.modelData)
                                        color: "#f2f2f2"
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: 9
                                    }

                                    Rectangle {
                                        visible: cell.current
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 8
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: root.theme.accent
                                        border.width: 1
                                        border.color: Qt.rgba(0, 0, 0, 0.55)
                                    }
                                }

                                MouseArea {
                                    id: cellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        if (root.selectedIndex !== index)
                                            root.selectedIndex = index
                                    }
                                    onClicked: root.applyPath(cell.modelData)
                                }
                            }
                        }

                        // Thanh cuộn mảnh, chỉ hiện khi grid dài hơn khung.
                        Rectangle {
                            visible: grid.contentHeight > grid.height + 1
                            width: 3
                            radius: 1.5
                            color: root.theme.colBorder
                            x: gridWrap.width - 4
                            y: grid.visibleArea.yPosition * grid.height
                            height: Math.max(24,
                                grid.visibleArea.heightRatio * grid.height)
                        }

                        Column {
                            anchors.centerIn: parent
                            width: Math.min(360, gridWrap.width - 40)
                            spacing: 6
                            visible: !root.scanning && root.filtered.length === 0

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰸉"
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 30
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: root.wallpapers.length === 0
                                    ? root.theme.tr("wallpaperEmpty")
                                    : root.theme.tr("wallpaperNoMatch")
                                color: root.theme.colFg
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsMd
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: root.theme.tr("wallpaperDirHint")
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: root.theme.fsXs
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.scanning && root.wallpapers.length === 0
                            text: root.theme.tr("working")
                            color: root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsMd
                        }
                    }
                }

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
                            width: 6
                            height: 6
                            radius: 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.errorText !== ""
                                ? root.theme.colRed
                                : root.theme.accent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: footerRow.width - hintText.implicitWidth - 24
                            elide: Text.ElideRight
                            text: root.statusText
                            color: root.errorText !== ""
                                ? root.theme.colRed
                                : root.theme.colMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    Text {
                        id: hintText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.theme.tr("wallpaperHint")
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }
    }
}
