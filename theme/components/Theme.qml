// Colours, font and the character grid every other component is laid out on.
// Values come from theme.conf (and theme.conf.user, which SDDM reads on top of it).
import QtQuick

QtObject {
    id: ui

    // SDDM's config object (a QQmlPropertyMap). Missing keys read as undefined.
    property var cfg: ({})
    // Height of the screen this theme instance is drawn on, for automatic font sizing.
    property real screenHeight: 1080

    function str(key, fallback) {
        const v = cfg ? cfg[key] : undefined
        if (v === undefined || v === null)
            return fallback
        // A value with a comma that isn't in quotes comes as a list.
        const s = (typeof v.join === "function" ? v.join(", ") : String(v)).trim()
        return s.length ? s : fallback
    }
    function num(key, fallback) {
        const n = Number(str(key, ""))
        return str(key, "") === "" || isNaN(n) ? fallback : n
    }
    function bool(key, fallback) {
        const s = str(key, "").toLowerCase()
        if (s === "true" || s === "yes" || s === "on" || s === "1")
            return true
        if (s === "false" || s === "no" || s === "off" || s === "0")
            return false
        return fallback
    }

    // ── colours ───────────────────────────────────────────────────────────
    readonly property color base: str("ColorBase", "#031620")         // window fill
    readonly property color surface: str("ColorSurface", "#05202e")   // field fill
    readonly property color border: str("ColorBorder", "#0d5982")
    readonly property color borderFocus: str("ColorBorderFocus", "#3caeec")
    readonly property color text: str("ColorText", "#ffffff")
    readonly property color muted: str("ColorMuted", "#58baee")
    readonly property color dim: str("ColorDim", "#0b4c6f")
    readonly property color accent: str("ColorAccent", "#3caeec")
    readonly property color accentText: str("ColorAccentText", "#010a0e")
    readonly property color selection: str("ColorSelection", "#0d5982")
    readonly property color error: str("ColorError", "#ed5a8b")
    readonly property color warning: str("ColorWarning", "#edbe5a")
    readonly property color success: str("ColorSuccess", "#5aed66")
    readonly property color shadow: str("ColorShadow", "#000000")

    // ── style ─────────────────────────────────────────────────────────────
    // "nvim": the screen is a terminal running Neovim (buffer line, dashboard, status line, command line).
    // "dialog": the older look, a dialog(1) window over the wallpaper with a tmux status line.
    readonly property bool nvim: str("Style", "nvim").toLowerCase() !== "dialog"
    // What the middle of the screen is painted with, and what a field is filled with.
    readonly property color paper: nvim ? surface : base
    readonly property color field: nvim ? base : surface
    // With a wallpaper set, how solid the terminal's background is over it (kitty's background_opacity).
    readonly property real paperOpacity: Math.max(0, Math.min(1, num("TerminalOpacity", 0.78)))
    // Nerd Font icons: on by default only when the font is one and is installed.
    readonly property string family: str("Font", "monospace")
    readonly property bool icons: bool("Icons", /nerd/i.test(family) && Qt.fontFamilies().indexOf(family) >= 0)

    // ── font and grid ─────────────────────────────────────────────────────
    readonly property int fontPx: {
        const n = num("FontSize", 0)
        return n > 0 ? Math.round(n) : Math.max(12, Math.min(48, Math.round(screenHeight / 60)))
    }
    readonly property font font: Qt.font({
        family: ui.family,
        pixelSize: fontPx,
        fixedPitch: true,
        hintingPreference: Font.PreferFullHinting,
        kerning: false
    })
    readonly property font fontBold: Qt.font({
        family: ui.family,
        pixelSize: fontPx,
        bold: true,
        fixedPitch: true,
        hintingPreference: Font.PreferFullHinting,
        kerning: false
    })

    readonly property FontMetrics metrics: FontMetrics { font: ui.font }
    // One terminal cell. Whole pixels, so every line on the grid lands on a pixel edge.
    // advanceWidth() is a method, so name metrics.font to re-run this when the font changes.
    readonly property int cw: {
        void metrics.font
        return Math.max(1, Math.round(metrics.advanceWidth("M")))
    }
    readonly property int ch: Math.max(1, Math.ceil(metrics.height * num("LineSpacing", 1.25)))

    readonly property int bw: Math.max(1, Math.round(num("BorderWidth", 2)))
    readonly property bool shadows: bool("Shadows", !nvim)
    readonly property bool cursorBlink: bool("CursorBlink", true)
    // Native rendering hints glyphs to the pixel grid, which is what a terminal looks like.
    readonly property int renderType: bool("NativeTextRendering", true) ? Text.NativeRendering : Text.QtRendering
}
