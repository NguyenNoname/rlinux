import QtQuick

Item {
    id: root

    property var theme
    property string initialHex: "#cba6f7"
    property real hue: 0.78
    property real sat: 0.55
    property real val: 0.92
    property bool loading: false

    signal colorPicked(string hex)

    implicitHeight: 176

    function clamp(value, low, high) {
        return Math.max(low, Math.min(high, value))
    }

    function hsvToHex(h, s, v) {
        var i = Math.floor(h * 6)
        var f = h * 6 - i
        var p = v * (1 - s)
        var q = v * (1 - f * s)
        var t = v * (1 - (1 - f) * s)
        var r = 0, g = 0, b = 0
        switch (i % 6) {
        case 0: r = v; g = t; b = p; break
        case 1: r = q; g = v; b = p; break
        case 2: r = p; g = v; b = t; break
        case 3: r = p; g = q; b = v; break
        case 4: r = t; g = p; b = v; break
        case 5: r = v; g = p; b = q; break
        }
        function channel(value) {
            var text = Math.round(clamp(value, 0, 1) * 255).toString(16)
            return text.length < 2 ? "0" + text : text
        }
        return "#" + channel(r) + channel(g) + channel(b)
    }

    function hexToHsv(value) {
        var match = /^#?([0-9a-fA-F]{6})$/.exec(value || "")
        if (!match)
            return null
        var hex = match[1]
        var r = parseInt(hex.substring(0, 2), 16) / 255
        var g = parseInt(hex.substring(2, 4), 16) / 255
        var b = parseInt(hex.substring(4, 6), 16) / 255
        var max = Math.max(r, g, b)
        var min = Math.min(r, g, b)
        var delta = max - min
        var h = 0
        if (delta > 0) {
            if (max === r)
                h = ((g - b) / delta) % 6
            else if (max === g)
                h = (b - r) / delta + 2
            else
                h = (r - g) / delta + 4
        }
        h = h / 6
        if (h < 0)
            h += 1
        return {
            "h": h,
            "s": max === 0 ? 0 : delta / max,
            "v": max
        }
    }

    function loadHex(value) {
        var hsv = hexToHsv(value)
        if (!hsv)
            return
        loading = true
        hue = hsv.h
        sat = hsv.s
        val = hsv.v
        loading = false
        svCanvas.requestPaint()
        hueCanvas.requestPaint()
    }

    function currentHex() {
        return hsvToHex(hue, sat, val)
    }

    function emitColor() {
        if (loading)
            return
        colorPicked(currentHex())
    }

    function setSv(px, py) {
        sat = clamp(px / Math.max(1, svSquare.width), 0, 1)
        val = 1 - clamp(py / Math.max(1, svSquare.height), 0, 1)
        emitColor()
    }

    function setHue(px) {
        hue = clamp(px / Math.max(1, hueBar.width), 0, 1)
        svCanvas.requestPaint()
        hueCanvas.requestPaint()
        emitColor()
    }

    onInitialHexChanged: {
        // Bỏ qua khi hex vừa được commit chính là màu đang kéo: tránh cursor
        // nhảy do lượng tử hoá 8-bit trong lúc kéo HSV.
        if (root.currentHex().toLowerCase() !== String(initialHex).toLowerCase())
            loadHex(initialHex)
    }
    Component.onCompleted: loadHex(initialHex)

    Rectangle {
        id: svSquare

        width: parent.width
        height: 150
        radius: root.theme.expressiveStyle ? 20 : 9
        clip: true
        color: Qt.hsva(root.hue, 1, 1, 1)

        Canvas {
            id: svCanvas
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = Qt.hsva(root.hue, 1, 1, 1)
                ctx.fillRect(0, 0, width, height)

                var white = ctx.createLinearGradient(0, 0, width, 0)
                white.addColorStop(0, "rgba(255,255,255,1)")
                white.addColorStop(1, "rgba(255,255,255,0)")
                ctx.fillStyle = white
                ctx.fillRect(0, 0, width, height)

                var black = ctx.createLinearGradient(0, 0, 0, height)
                black.addColorStop(0, "rgba(0,0,0,0)")
                black.addColorStop(1, "rgba(0,0,0,1)")
                ctx.fillStyle = black
                ctx.fillRect(0, 0, width, height)
            }
        }

        Rectangle {
            width: 14
            height: 14
            radius: root.theme.radiusChip
            x: Math.round(root.sat * (svSquare.width - width))
            y: Math.round((1 - root.val) * (svSquare.height - height))
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"
            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: root.theme.expressiveStyle ? height / 2 : 4
                color: root.hsvToHex(root.hue, root.sat, root.val)
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.35)
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            onPressed: function(mouse) { root.setSv(mouse.x, mouse.y) }
            onPositionChanged: function(mouse) {
                if (pressed)
                    root.setSv(mouse.x, mouse.y)
            }
        }
    }

    Item {
        id: hueBar

        width: parent.width
        height: 14
        anchors.top: svSquare.bottom
        anchors.topMargin: 10

        Rectangle {
            id: hueTrack
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 10
            radius: root.theme.expressiveStyle ? height / 2 : 5
            clip: true

            Canvas {
                id: hueCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.reset()
                    var gradient = ctx.createLinearGradient(0, 0, width, 0)
                    gradient.addColorStop(0.0, "#ff0000")
                    gradient.addColorStop(0.17, "#ffff00")
                    gradient.addColorStop(0.33, "#00ff00")
                    gradient.addColorStop(0.5, "#00ffff")
                    gradient.addColorStop(0.67, "#0000ff")
                    gradient.addColorStop(0.83, "#ff00ff")
                    gradient.addColorStop(1.0, "#ff0000")
                    ctx.fillStyle = gradient
                    ctx.fillRect(0, 0, width, height)
                }
            }
        }

        Rectangle {
            width: 14
            height: 14
            radius: root.theme.radiusChip
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(root.hue * (hueBar.width - width))
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"
            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: root.theme.expressiveStyle ? height / 2 : 4
                color: Qt.hsva(root.hue, 1, 1, 1)
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: function(mouse) { root.setHue(mouse.x) }
            onPositionChanged: function(mouse) {
                if (pressed)
                    root.setHue(mouse.x)
            }
        }
    }
}
