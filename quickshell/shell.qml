//@ pragma UseQApplication
import Quickshell
import "./shared"
import "./bar"
import "./dock"
import "./controlcenter"
import "./launcher"
import "./theme"

ShellRoot {
    id: root

    Theme {
        id: theme
    }

    NotificationManager {
        id: notifManager
    }

    AppLauncherState {
        id: launcherState
    }

    Bar {
        id: bar
        theme: theme
        notifManager: notifManager
        launcher: launcherState
        themeMenu: themeMenu
    }

    NotificationToasts {
        theme: theme
        notifManager: notifManager
        notificationPanel: bar.controlCenter
    }

    SideDock {
        theme: theme
    }

    ThemeMenu {
        id: themeMenu
        theme: theme
        controlCenter: bar.controlCenter
    }

    AppLauncher {
        theme: theme
        state: launcherState
    }
}
