import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

PanelWindow {
    id: root

    required property var theme
    required property var state

    IpcHandler {
        target: "applauncher"

        function toggle(): void { root.state.toggle() }
        function open(): void { root.state.show() }
        function close(): void { root.state.hide() }
        function mode(m: string): void { expView.setMode(m) }
        function query(t: string): void { expView.setQuery(t) }
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.state.launcherVisible
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-launcher"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusiveZone: -1
    color: "transparent"

    // Chỉ nhận input khi launcher mở
    mask: Region {
        item: root.state.launcherVisible ? maskCover : null
    }

    Item {
        id: maskCover
        anchors.fill: parent
    }

    // ── State ──────────────────────────────────────────────────────────────
    property string searchQuery: ""
    property int selectedIndex: 0
    readonly property bool exp: theme.expressiveStyle
    readonly property bool isSearching: searchQuery.trim() !== ""

    readonly property var filteredApps: {
        var q = searchQuery.trim().toLowerCase()
        var vals = (DesktopEntries.applications.values !== undefined)
            ? DesktopEntries.applications.values
            : []

        if (q !== "") {
            return vals.filter(function (e) {
                if ((e.name || "").toLowerCase().indexOf(q) !== -1)
                    return true
                if (e.genericName && e.genericName.toLowerCase().indexOf(q) !== -1)
                    return true
                var kws = e.keywords
                if (kws) {
                    var kwText = ""
                    if (typeof kws === "string") {
                        kwText = kws.toLowerCase()
                    } else {
                        for (var i = 0; i < kws.length; i++)
                            kwText += " " + String(kws[i]).toLowerCase()
                    }
                    if (kwText.indexOf(q) !== -1)
                        return true
                }
                return false
            }).sort(function (a, b) {
                return (a.name || "").localeCompare(b.name || "")
            })
        }

        // Mặc định: app dùng gần đây lên trước, sau đó theo alphabet
        var recent = root.state.recentIds
        return vals.slice().sort(function (a, b) {
            var ai = recent.indexOf(a.id)
            var bi = recent.indexOf(b.id)
            if (ai !== -1 && bi !== -1)
                return ai - bi
            if (ai !== -1)
                return -1
            if (bi !== -1)
                return 1
            return (a.name || "").localeCompare(b.name || "")
        })
    }

    onFilteredAppsChanged: selectedIndex = 0

    // ── Accent colours (Gruvbox) ───────────────────────────────────────────
    readonly property color accentFill: theme.expressiveStyle
        ? theme.accent
        : Qt.rgba(theme.colTeal.r, theme.colTeal.g, theme.colTeal.b, 0.16)
    readonly property color accentIcon: theme.expressiveStyle
        ? theme.onAccent
        : Qt.rgba(theme.colTeal.r, theme.colTeal.g, theme.colTeal.b, 0.26)
    readonly property color fgDim: Qt.rgba(theme.colFg.r, theme.colFg.g, theme.colFg.b, 0.72)

    // ── Panel geometry ─────────────────────────────────────────────────────
    readonly property int maxVisible: 7
    readonly property int itemH: 42
    readonly property int panelW: 440
    readonly property int panelH: (root.exp ? 106 : 88)
        + Math.min(filteredApps.length, maxVisible) * itemH

    function launchEntry(entry) {
        if (!entry)
            return
        root.state.recordLaunch(entry.id)
        entry.execute()
        root.state.hide()
    }

    function navigate(delta) {
        if (filteredApps.length === 0)
            return
        selectedIndex = (selectedIndex + delta + filteredApps.length) % filteredApps.length
        if (!root.exp)
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
    }

    Connections {
        target: root.state

        function onLauncherVisibleChanged() {
            if (root.state.launcherVisible) {
                searchInput.text = ""
                root.searchQuery = ""
                root.selectedIndex = 0
                Qt.callLater(function () { searchInput.forceActiveFocus() })
            }
        }
    }

    // Click ra ngoài → đóng
    MouseArea {
        anchors.fill: parent
        enabled: root.state.launcherVisible
        onClicked: {
            root.state.hide()
        }
    }

    // ── Panel ──────────────────────────────────────────────────────────────
    Rectangle {
        id: panel

        visible: !root.exp
        width: root.panelW
        height: root.panelH
        clip: true

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom

        color: root.theme.shellBg
        topLeftRadius: root.theme.radiusLg
        topRightRadius: root.theme.radiusLg
        bottomLeftRadius: 0
        bottomRightRadius: 0
        border.color: root.theme.colBorder
        border.width: root.theme.expressiveStyle ? 0 : 1

        Behavior on height {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        transform: Translate {
            y: root.state.launcherVisible ? 0 : root.panelH + 6

            Behavior on y {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Nuốt click vào nền panel để không bị MouseArea ngoài đóng
        MouseArea {
            anchors.fill: parent
        }

        Column {
            anchors {
                top: parent.top
                topMargin: 12
                left: parent.left
                leftMargin: 12
                right: parent.right
                rightMargin: 12
            }
            spacing: 0

            // Drag handle
            Rectangle {
                width: 36
                height: 4
                radius: 2
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.rgba(root.theme.colMuted.r, root.theme.colMuted.g, root.theme.colMuted.b, 0.35)
            }

            Item {
                width: 1
                height: 8
            }

            // ── Search box ─────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                height: 44
                radius: root.exp ? height / 2 : root.theme.radiusMd
                color: root.exp ? root.theme.colWell : root.theme.colSoft

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.color: root.theme.colTeal
                    border.width: 1
                    opacity: searchInput.activeFocus ? 0.55 : (root.exp ? 0.30 : 0)

                    Behavior on opacity {
                        NumberAnimation { duration: 150 }
                    }
                }

                Row {
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 14
                    }
                    spacing: 10

                    Text {
                        width: 18
                        text: "󰍉"
                        color: root.theme.colMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: root.theme.fsLg
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item {
                        width: parent.width - 28
                        height: parent.height

                        Text {
                            anchors.fill: parent
                            text: "Search apps…"
                            color: root.theme.colMuted
                            opacity: 0.6
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsLg
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text === "" && searchInput.preeditText === ""
                        }

                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            color: root.theme.colFg
                            selectionColor: root.accentFill
                            font.family: root.theme.fontFamily
                            font.pixelSize: root.theme.fsLg
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            onTextChanged: root.searchQuery = text + preeditText
                            onPreeditTextChanged: root.searchQuery = text + preeditText

                            Keys.onPressed: function (event) {
                                if (event.key === Qt.Key_Up) {
                                    root.navigate(-1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Down) {
                                    root.navigate(1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (searchInput.preeditText !== "") {
                                        event.accepted = false
                                        return
                                    }
                                    if (root.filteredApps.length > 0)
                                        root.launchEntry(root.filteredApps[root.selectedIndex])
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    root.state.hide()
                                    event.accepted = true
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: 1
                height: 8
            }

            // ── App list ───────────────────────────────────────────────────
            ListView {
                id: listView

                width: parent.width
                height: Math.min(root.filteredApps.length, root.maxVisible) * root.itemH
                model: root.filteredApps
                clip: true
                interactive: false

                MouseArea {
                    anchors.fill: parent
                    onWheel: function (wheel) {
                        if (wheel.angleDelta.y < 0)
                            root.navigate(1)
                        else
                            root.navigate(-1)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredApps.length === 0
                    text: "No apps found"
                    color: root.theme.colMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: root.theme.fsLg
                }

                delegate: Item {
                    id: appRow

                    required property var modelData
                    required property int index

                    width: listView.width
                    height: root.itemH

                    readonly property bool sel: root.selectedIndex === index
                    readonly property bool isRecent: !root.isSearching
                        && root.state.recentIds.indexOf(modelData.id) !== -1
                        && root.state.recentIds.indexOf(modelData.id) < 5
                    property bool hovered: false

                    Rectangle {
                        anchors {
                            fill: parent
                            topMargin: 2
                            bottomMargin: 2
                        }
                        radius: root.theme.expressiveStyle ? 14 : root.theme.radiusMd
                        color: appRow.sel
                            ? root.accentFill
                            : (appRow.hovered
                                ? root.theme.colHover
                                : (root.exp ? root.theme.colSoft : "transparent"))

                        Behavior on color {
                            ColorAnimation { duration: 100 }
                        }

                        Row {
                            anchors {
                                fill: parent
                                leftMargin: 8
                                rightMargin: 8
                            }
                            spacing: 12

                            // Icon bubble
                            Rectangle {
                                width: 36
                                height: 36
                                radius: root.exp ? 12 : 9
                                anchors.verticalCenter: parent.verticalCenter
                                color: appRow.sel
                                    ? (root.exp
                                        ? Qt.rgba(1, 1, 1, 0.34)
                                        : root.accentIcon)
                                    : (root.exp ? root.theme.colWell : root.theme.colSoft)

                                Behavior on color {
                                    ColorAnimation { duration: 100 }
                                }

                                Image {
                                    id: appIcon
                                    anchors.centerIn: parent
                                    width: 22
                                    height: 22
                                    source: (modelData.icon && modelData.icon !== "")
                                        ? "image://icon/" + modelData.icon
                                        : ""
                                    smooth: true
                                    mipmap: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: appIcon.status !== Image.Ready
                                    text: (modelData.name || "?").charAt(0).toUpperCase()
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 15
                                    font.bold: true
                                    color: appRow.sel
                                        ? (root.theme.expressiveStyle
                                            ? root.theme.onAccent
                                            : root.theme.colTeal)
                                        : root.theme.colFg

                                    Behavior on color {
                                        ColorAnimation { duration: 100 }
                                    }
                                }
                            }

                            // Name + subtitle
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    text: modelData.name
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: root.theme.fsLg
                                    font.weight: appRow.sel ? Font.Medium : Font.Normal
                                    color: appRow.sel
                                        ? (root.theme.expressiveStyle
                                            ? root.theme.onAccent
                                            : root.theme.colFg)
                                        : root.fgDim

                                    Behavior on color {
                                        ColorAnimation { duration: 100 }
                                    }
                                }

                                Row {
                                    spacing: 6
                                    visible: appRow.isRecent || modelData.genericName !== ""

                                    Rectangle {
                                        visible: appRow.isRecent
                                        width: recentLabel.width + 8
                                        height: 14
                                        radius: root.exp ? height / 2 : 4
                                        color: appRow.sel
                                            ? Qt.rgba(1, 1, 1, 0.30)
                                            : Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                                                root.theme.accent.b, 0.20)
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            id: recentLabel
                                            anchors.centerIn: parent
                                            text: "recent"
                                            color: appRow.sel
                                                ? root.theme.onAccent
                                                : root.theme.accent
                                            font.family: root.theme.fontFamily
                                            font.pixelSize: 9
                                        }
                                    }

                                    Text {
                                        visible: modelData.genericName !== ""
                                        text: modelData.genericName
                                        color: appRow.sel && root.exp
                                            ? root.theme.onAccent
                                            : root.theme.colMuted
                                        opacity: appRow.sel && root.exp ? 0.74 : 1
                                        font.family: root.theme.fontFamily
                                        font.pixelSize: root.theme.fsSm
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: appRow.hovered = true
                            onExited: appRow.hovered = false
                            onClicked: root.launchEntry(modelData)
                            onWheel: function (wheel) {
                                if (wheel.angleDelta.y < 0)
                                    root.navigate(1)
                                else
                                    root.navigate(-1)
                            }
                        }
                    }
                }
            }

            Item {
                width: 1
                height: root.exp ? 2 : 4
            }

            // Gợi ý phím kiểu keycap dưới đáy panel (chỉ style 2).
            Item {
                visible: root.exp
                width: parent.width
                height: root.exp ? 18 : 0

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: ["↑↓", "Enter", "Esc"]

                        delegate: Rectangle {
                            required property string modelData
                            width: keyLabel.implicitWidth + 12
                            height: 16
                            radius: 8
                            color: root.theme.colWell

                            Text {
                                id: keyLabel
                                anchors.centerIn: parent
                                text: modelData
                                color: root.theme.colMuted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 8
                            }
                        }
                    }
                }
            }
        }
    }

    // Launcher kiểu video (chỉ style "Giống video"): sheet tối dính đáy với lưới
    // “Most used” + thẻ chi tiết app đang chọn.
    ExpressiveLauncher {
        id: expView

        visible: root.exp
        anchors.fill: parent
        theme: root.theme
        state: root.state
        apps: root.filteredApps
        selectedIndex: root.selectedIndex
        query: root.searchQuery

        onQueryEdited: function (text) {
            if (root.searchQuery !== text)
                root.searchQuery = text
        }
        onNavigate: function (delta) { root.navigate(delta) }
        onLaunchRequested: {
            if (root.filteredApps.length > 0)
                root.launchEntry(root.filteredApps[Math.min(root.selectedIndex,
                    root.filteredApps.length - 1)])
        }
        onLaunchAt: function (index) {
            if (index >= 0 && index < root.filteredApps.length)
                root.launchEntry(root.filteredApps[index])
        }
        onHoverIndex: function (index) {
            if (index >= 0 && index < root.filteredApps.length)
                root.selectedIndex = index
        }
        onCloseRequested: root.state.hide()
    }
}
