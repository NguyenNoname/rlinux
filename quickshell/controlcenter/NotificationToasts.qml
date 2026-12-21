import Quickshell
import Quickshell.Wayland
import QtQuick
import "../shared"

PanelWindow {
    id: toastLayer

    required property var theme
    required property var notifManager
    required property var notificationPanel

    anchors {
        top: true
        right: toastLayer.theme.expressiveStyle
    }

    margins {
        top: toastLayer.theme.expressiveStyle ? (toastLayer.theme.barH + 8) : 0
        right: toastLayer.theme.expressiveStyle ? 12 : 0
    }

    // Ẩn toast khi Control Center đang mở: thông báo đã hiện trong panel.
    visible: !toastLayer.notificationPanel.isOpen

    // Layer riêng, nằm dưới bar và căn giữa màn hình.
    implicitWidth: 480
    implicitHeight: 176
    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-notifications"

    mask: Region {
        item: toastColumn
    }

    Column {
        id: toastColumn

        width: 460
        anchors.horizontalCenter: parent.horizontalCenter
        y: 6
        spacing: 6

        Repeater {
            model: toastLayer.notifManager.toasts

            delegate: Item {
                id: toastWrap

                required property int key
                required property var appName
                required property var summary
                required property var body
                required property int urgency
                required property int timeout

                readonly property var toastData: ({
                    "key": key,
                    "appName": appName,
                    "summary": summary,
                    "body": body,
                    "urgency": urgency,
                    "timeout": timeout
                })

                width: toastColumn.width
                height: toast.height

                NotificationToast {
                    id: toast
                    anchors.horizontalCenter: parent.horizontalCenter
                    theme: toastLayer.theme
                    toastData: toastWrap.toastData
                    manager: toastLayer.notifManager
                    notificationPanel: toastLayer.notificationPanel
                }
            }
        }
    }
}
