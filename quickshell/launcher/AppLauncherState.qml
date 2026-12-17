import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool launcherVisible: false
    property var recentIds: []

    property FileView recentsFile: FileView {
        path: Quickshell.cacheDir + "/launcher-recents.json"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        try {
            var parsed = JSON.parse(recentsFile.text() || "[]")
            if (Array.isArray(parsed))
                recentIds = parsed
        } catch (e) {
            recentIds = []
        }
    }

    function toggle() { launcherVisible = !launcherVisible }
    function show() { launcherVisible = true }
    function hide() { launcherVisible = false }

    function recordLaunch(id) {
        var list = recentIds.slice()
        var idx = list.indexOf(id)
        if (idx !== -1)
            list.splice(idx, 1)
        list.unshift(id)
        if (list.length > 12)
            list = list.slice(0, 12)
        recentIds = list
        recentsFile.setText(JSON.stringify(list))
    }

    function clearRecents() {
        recentIds = []
        recentsFile.setText("[]")
    }
}
