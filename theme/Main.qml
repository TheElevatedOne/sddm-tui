// tui — a terminal-style SDDM theme. SDDM creates one of these per screen.
import QtQuick
import "components"

Item {
    id: root

    width: 1920
    height: 1080

    // SDDM sets primaryScreen per view; older versions don't, so treat that as primary.
    readonly property bool isPrimary: typeof primaryScreen === "undefined" ? true : !!primaryScreen
    // SDDM's context objects. Read here, where no property shadows their names.
    readonly property var greeter: typeof sddm === "undefined" ? null : sddm
    readonly property var users: typeof userModel === "undefined" ? null : userModel
    readonly property var sessions: typeof sessionModel === "undefined" ? null : sessionModel
    readonly property var keys: typeof keyboard === "undefined" ? null : keyboard

    Theme {
        id: theme
        cfg: typeof config === "undefined" ? ({}) : config
        screenHeight: root.height
    }

    Background {
        id: background
        anchors.fill: parent
        ui: theme
        source: {
            const p = theme.str("Background", "")
            return p ? Qt.resolvedUrl(p) : ""
        }
        fallback: theme.str("BackgroundColor", theme.base)
        blur: theme.bool("Blur", true)
        blurMax: Math.max(1, Math.min(64, theme.num("BlurRadius", 64)))
        blurAmount: Math.max(0, Math.min(1, theme.num("BlurAmount", 1.0)))
        blurMultiplier: Math.max(0, theme.num("BlurMultiplier", 0.6))
        brightness: theme.num("BackgroundBrightness", 0)
        saturation: theme.num("BackgroundSaturation", 0)
        contrast: theme.num("BackgroundContrast", 0)
        dimColor: theme.str("DimColor", "#000000")
        dimOpacity: Math.max(0, Math.min(1, theme.num("Dim", 0.3)))
    }

    // The terminal's own background. Over a wallpaper it is as see-through as the terminal is set to be.
    Rectangle {
        anchors.fill: parent
        visible: theme.nvim
        color: theme.paper
        opacity: background.hasImage ? theme.paperOpacity : 1
    }

    Loader {
        anchors.fill: parent
        focus: true
        sourceComponent: root.isPrimary ? loginScreen : otherScreen
    }

    Component {
        id: loginScreen
        Login {
            ui: theme
            sddm: root.greeter
            userModel: root.users
            sessionModel: root.sessions
            keyboard: root.keys
        }
    }

    Component {
        id: otherScreen
        Item {
            property date now: new Date()
            Timer {
                interval: 1000
                repeat: true
                running: clock.visible
                onTriggered: parent.now = new Date()
            }
            BigClock {
                id: clock
                ui: theme
                visible: theme.str("SecondaryScreen", "clock") === "clock"
                anchors.centerIn: parent
                now: parent.now
                format: theme.str("ClockFormat", "hh:mm")
                color: theme.dim
            }
        }
    }
}
