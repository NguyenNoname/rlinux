import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property bool launcherVisible: false
    property var recentIds: []
    property var counts: ({})

    property FileView recentsFile: FileView {
        path: Quickshell.cacheDir + "/launcher-recents.json"
        blockLoading: true
        printErrors: false
    }

    property FileView countsFile: FileView {
        path: Quickshell.cacheDir + "/launcher-counts.json"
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
        try {
            var parsedCounts = JSON.parse(countsFile.text() || "{}")
            if (parsedCounts && typeof parsedCounts === "object" && !Array.isArray(parsedCounts))
                counts = parsedCounts
        } catch (e2) {
            counts = ({})
        }
    }

    function toggle() { launcherVisible = !launcherVisible }
    function show() { launcherVisible = true }
    function hide() { launcherVisible = false }

    function launchCount(id) {
        return counts && counts[id] ? counts[id] : 0
    }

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

        // Đếm số lần mở cho chip “Opened N times” trong thẻ chi tiết.
        var nextCounts = {}
        for (var k in counts)
            nextCounts[k] = counts[k]
        nextCounts[id] = (nextCounts[id] || 0) + 1
        counts = nextCounts
        countsFile.setText(JSON.stringify(nextCounts))
    }

    function clearRecents() {
        recentIds = []
        recentsFile.setText("[]")
    }
}
