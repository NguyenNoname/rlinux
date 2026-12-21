import Quickshell
import Quickshell.Io
import QtQuick

Text {
    id: root

    required property var theme

    property string cavaText: "▁▁▁▁▁▁▁▁▁▁▁▁"
    property bool cavaHasSignal: false

    Process {
        id: cavaProc
        running: true
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]

        stdout: SplitParser {
            onRead: function(data) {
                var icons = ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
                var p = data.split(";")
                var s = ""
                var anyUp = false
                for (var i = 0; i < p.length; i++) {
                    if (p[i] === "") continue
                    var n = parseInt(p[i])
                    if (isNaN(n)) n = 0
                    n = Math.max(0, Math.min(7, n))
                    if (n > 0) anyUp = true
                    s += icons[n]
                }
                if (s !== "" && s !== root.cavaText) {
                    root.cavaText = s
                }
                if (anyUp !== root.cavaHasSignal) {
                    root.cavaHasSignal = anyUp
                }
            }
        }

        onRunningChanged: {
            if (!running)
                cavaRestart.restart()
        }
    }

    Timer {
        id: cavaRestart
        interval: 2000
        onTriggered: cavaProc.running = true
    }

    text: root.cavaText
    color: root.cavaHasSignal ? root.theme.colTeal : root.theme.colMuted
    // Ký tự block sóng (▁▂▃…) phải dùng font monospace của Nerd Font; nếu để
    // font UI (Roboto Flex) thì glyph bị rộng, tràn khỏi khung 84px đè lên bell.
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 10
    font.weight: Font.Bold
    font.letterSpacing: 0
    font.kerning: false
    font.hintingPreference: Font.PreferNoHinting
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    height: 22
    width: 84
}
