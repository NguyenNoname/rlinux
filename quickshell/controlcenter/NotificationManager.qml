import Quickshell
import Quickshell.Services.Notifications
import QtQuick

Scope {
    id: manager

    property bool dndOn: false

    // Tối đa 2 toast để cả 2 pill thông báo cùng hiện như reference.
    property int toastSerial: 0
    readonly property int maxToasts: 2

    ListModel {
        id: toastModel
    }

    // Dùng ListModel thay vì mảng JS để thêm/bớt toast không làm
    // các pill đang hiện bị tạo lại và chạy lại animation.
    readonly property var toasts: toastModel

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: function(notification) {
            // DND chặn thông báo mới, nhưng vẫn cho thông báo Critical đi qua.
            if (!manager.dndOn || notification.urgency === NotificationUrgency.Critical) {
                notification.tracked = true
                manager.pushToast(notification)
            }
        }
    }

    readonly property var notifications: {
        var tn = server.trackedNotifications
        var raw = (tn && tn.values !== undefined) ? tn.values : (tn || [])
        var list = []
        for (var i = raw.length - 1; i >= 0; i--) {
            if (raw[i])
                list.push(raw[i])
        }
        return list
    }

    readonly property int count: notifications.length

    function pushToast(notification) {
        if (!notification)
            return
        toastSerial += 1
        var item = {
            "key": toastSerial,
            "notificationId": notification.id,
            "appName": notification.appName || "Notification",
            "summary": notification.summary || "",
            "body": notification.body || "",
            "urgency": notification.urgency,
            "timeout": (notification.urgency === NotificationUrgency.Critical) ? 8000 : 5000
        }
        while (toastModel.count >= maxToasts)
            toastModel.remove(toastModel.count - 1)
        toastModel.insert(0, item)
    }

    function removeToast(key) {
        for (var i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).key === key) {
                toastModel.remove(i)
                return
            }
        }
    }

    function removeToastFor(notification) {
        for (var i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).notificationId === notification.id) {
                toastModel.remove(i)
                return
            }
        }
    }

    function dismiss(notification) {
        if (!notification)
            return
        removeToastFor(notification)
        if (typeof notification.dismiss === "function")
            notification.dismiss()
    }

    function clearAll() {
        toastModel.clear()
        var list = notifications
        for (var i = 0; i < list.length; i++) {
            if (list[i] && typeof list[i].dismiss === "function")
                list[i].dismiss()
        }
    }
}
