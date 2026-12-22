import QtQuick

// Cụm trạng thái bên phải bar (dùng cho Island + Utility):
// pin · Wi-Fi · Bluetooth · thông báo · âm lượng · độ sáng · cài đặt · chụp màn hình.
// Icon 22px, hover tròn accent, số % nhỏ đi kèm pin/âm lượng cho gọn mà rõ.
Row {
    id: root

    required property var theme
    required property var cc
    required property var notifManager
    required property var settingsMenu

    spacing: 2

    readonly property bool charging: cc.batteryState === "Charging"
    readonly property bool lowBattery: cc.batteryPct >= 0 && cc.batteryPct <= 15 && !charging
    readonly property color idleInk: root.theme.mixColor(root.theme.colFg,
        root.theme.colMuted, 0.22)

    function batteryGlyph() {
        if (root.cc.batteryPct < 0)
            return "󰂑"
        if (root.charging)
            return "󰂄"
        if (root.cc.batteryState === "Full")
            return "󰁹"
        var p = root.cc.batteryPct
        if (p >= 95) return "󰁹"
        if (p >= 85) return "󰂂"
        if (p >= 70) return "󰂁"
        if (p >= 55) return "󰂀"
        if (p >= 45) return "󰁿"
        if (p >= 30) return "󰁾"
        if (p >= 20) return "󰁽"
        if (p >= 10) return "󰁼"
        if (p >= 5) return "󰁻"
        return "󰁺"
    }

    component IconBtn: Item {
        id: btn

        property string glyph: ""
        property string label: ""
        property color tint: root.idleInk
        property color hoverTint: root.theme.accent
        property bool wheelEnabled: false
        signal tapped()
        signal secondaryTapped()
        signal wheeled(int direction)

        width: 22 + (label !== "" ? labelText.implicitWidth + 3 : 0)
        height: 22

        Rectangle {
            width: 22
            height: 22
            radius: 11
            color: area.containsMouse
                ? Qt.rgba(root.theme.accent.r, root.theme.accent.g,
                    root.theme.accent.b, 0.18)
                : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            x: (22 - implicitWidth) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: btn.glyph
            color: area.containsMouse ? btn.hoverTint : btn.tint
            font.family: root.theme.fontFamily
            font.pixelSize: 13
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            id: labelText
            x: 23
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.label !== ""
            text: btn.label
            color: root.theme.colMuted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
            font.bold: true
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.LeftButton)
                    btn.tapped()
                else if (mouse.button === Qt.RightButton)
                    btn.secondaryTapped()
            }
            onWheel: function(wheel) {
                if (!btn.wheelEnabled)
                    return
                if (wheel.angleDelta.y > 0)
                    btn.wheeled(1)
                else if (wheel.angleDelta.y < 0)
                    btn.wheeled(-1)
            }
        }
    }

    component Sep: Rectangle {
        width: 1
        height: 12
        radius: 0.5
        anchors.verticalCenter: parent.verticalCenter
        color: root.theme.mixColor(root.theme.colBorder, root.theme.colFg, 0.08)
    }

    // 1) Pin (hiện khi máy có pin)
    IconBtn {
        visible: root.cc.batteryPct >= 0
        glyph: root.batteryGlyph()
        label: root.cc.batteryPct >= 0 ? root.cc.batteryPct + "%" : ""
        tint: root.charging
            ? root.theme.colTeal
            : (root.lowBattery ? root.theme.colRed : root.idleInk)
        hoverTint: root.lowBattery ? root.theme.colRed : root.theme.accent
        onTapped: root.cc.open()
    }

    // 2) Wi-Fi — bấm: mở CC, chuột phải: bật/tắt nhanh
    IconBtn {
        glyph: root.cc.wifiOn ? "󰤨" : "󰖪"
        tint: root.cc.wifiOn ? root.idleInk : root.theme.colMuted
        onTapped: root.cc.open()
        onSecondaryTapped: {
            root.cc.wifiOn = !root.cc.wifiOn
            root.cc.execCmd(["nmcli", "radio", "wifi", root.cc.wifiOn ? "on" : "off"])
        }
    }

    // 3) Bluetooth — bấm: mở CC, chuột phải: bật/tắt nhanh
    IconBtn {
        glyph: root.cc.btOn ? "󰂯" : "󰂲"
        tint: root.cc.btOn ? root.idleInk : root.theme.colMuted
        onTapped: root.cc.open()
        onSecondaryTapped: {
            root.cc.btOn = !root.cc.btOn
            root.cc.execCmd(["bluetoothctl", "power", root.cc.btOn ? "on" : "off"])
        }
    }

    Sep {}

    // 4) Thông báo (bấm mở CC, chuột phải bật/tắt DND)
    NotificationBell {
        theme: root.theme
        notifManager: root.notifManager
        controlCenter: root.cc
        anchors.verticalCenter: parent.verticalCenter
    }

    // 5) Âm lượng — bấm: tắt/bật tiếng, con lăn: ±5%
    IconBtn {
        glyph: root.cc.volMuted
            ? "󰖁"
            : (root.cc.volPct >= 50 ? "󰕾" : (root.cc.volPct > 0 ? "󰖀" : "󰕿"))
        label: root.cc.volMuted ? "" : root.cc.volPct + ""
        tint: root.cc.volMuted ? root.theme.colMuted : root.idleInk
        wheelEnabled: true
        onTapped: root.cc.toggleMute()
        onWheeled: function(dir) { root.cc.setVolume(root.cc.volPct + dir * 5) }
    }

    // 6) Độ sáng — bấm: mở CC, con lăn: ±5%
    IconBtn {
        glyph: root.cc.brightPct <= 15 ? "󰃞" : "󰃠"
        tint: root.idleInk
        wheelEnabled: true
        onTapped: root.cc.open()
        onWheeled: function(dir) { root.cc.setBrightness(root.cc.brightPct + dir * 5) }
    }

    // 7) Chấm hồng + thời gian đang ghi (hiện khi OBS đang chạy)
    Item {
        id: rec

        visible: root.cc.obsRunning
        width: visible ? recRow.implicitWidth + 10 : 0
        height: 25

        property int secs: 0

        Connections {
            target: root.cc
            function onObsRunningChanged() {
                if (!root.cc.obsRunning)
                    rec.secs = 0
            }
        }

        Timer {
            interval: 1000
            repeat: true
            running: root.cc.obsRunning
            onTriggered: rec.secs += 1
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: recArea.containsMouse
            color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.20)
        }

        Row {
            id: recRow
            anchors.centerIn: parent
            spacing: 5

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 7
                height: 7
                radius: 3.5
                color: root.theme.colRed

                SequentialAnimation on opacity {
                    running: root.cc.obsRunning
                    loops: Animation.Infinite
                    NumberAnimation { from: 1.0; to: 0.3; duration: 650 }
                    NumberAnimation { from: 0.3; to: 1.0; duration: 650 }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.floor(rec.secs / 60) + ":" + (rec.secs % 60 < 10 ? "0" : "") + (rec.secs % 60)
                color: root.theme.colFg
                font.family: root.theme.fontFamily
                font.pixelSize: 12
                font.bold: true
            }
        }

        MouseArea {
            id: recArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.cc.open()
        }
    }

    Sep {}

    // 8) Cài đặt
    IconBtn {
        glyph: "󰒓"
        tint: root.idleInk
        onTapped: root.settingsMenu.open()
    }

    // 9) Chụp màn hình vùng chọn
    IconBtn {
        glyph: "󰕧"
        tint: root.idleInk
        onTapped: {
            root.cc.execCmd(["sh", "-c", "mkdir -p \"$HOME/Pictures/Screenshots\"; grim -g \"$(slurp)\" \"$HOME/Pictures/Screenshots/Screenshot_$(date +%Y%m%d_%H%M%S).png\""])
        }
    }
}
