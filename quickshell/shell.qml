//@ pragma UseQApplication
import Quickshell
import "./shared"
import "./bar"
import "./dock"
import "./controlcenter"
import "./launcher"
import "./theme"
import "./settings"
import "./osd"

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
        settingsMenu: settingsMenu
        wallpaperPicker: wallpaperPicker
    }

    NotificationToasts {
        theme: theme
        notifManager: notifManager
        notificationPanel: bar.controlCenter
    }

    SideDock {
        theme: theme
    }

    WallpaperPicker {
        id: wallpaperPicker
        theme: theme
    }

    ThemeMenu {
        id: themeMenu
        theme: theme
        controlCenter: bar.controlCenter
        wallpaperPicker: wallpaperPicker
        settingsMenu: settingsMenu
    }

    SettingsMenu {
        id: settingsMenu
        theme: theme
        controlCenter: bar.controlCenter
        themeMenu: themeMenu
        wallpaperPicker: wallpaperPicker
        notifManager: notifManager
    }

    AppLauncher {
        theme: theme
        state: launcherState
    }

    ExpressiveOsd {
        theme: theme
    }
}
