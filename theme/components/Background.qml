// Wallpaper with an optional Gaussian blur, colour grading and a dim layer on top.
// The image is drawn larger than the screen by the blur radius, so the blur has real
// pixels to sample at the edges and the borders don't fade out.
import QtQuick
import QtQuick.Effects

Item {
    id: bg

    required property Theme ui
    property url source
    property bool blur: true
    property int blurMax: 64
    property real blurAmount: 1.0
    property real blurMultiplier: 0.5
    property real brightness: 0
    property real saturation: 0
    property real contrast: 0
    property color dimColor: "#000000"
    property real dimOpacity: 0.35
    property color fallback: ui.base

    readonly property bool animated: /\.(gif|webp|apng)$/i.test(String(source))
    readonly property bool hasImage: String(source).length > 0 && loader.item !== null
                                     && loader.item.status === Image.Ready
    readonly property bool graded: brightness !== 0 || saturation !== 0 || contrast !== 0
    readonly property int pad: blur ? Math.ceil(blurMax * (1 + blurMultiplier)) + 8 : 0

    clip: true

    Rectangle {
        anchors.fill: parent
        color: bg.fallback
    }

    Loader {
        id: loader
        x: -bg.pad
        y: -bg.pad
        width: bg.width + 2 * bg.pad
        height: bg.height + 2 * bg.pad
        active: String(bg.source).length > 0
        sourceComponent: bg.animated ? animatedImage : stillImage
    }

    Component {
        id: stillImage
        Image {
            source: bg.source
            visible: !bg.blur && !bg.graded
            fillMode: Image.PreserveAspectCrop
            // Decode at screen size: the blur hides the difference and big wallpapers stay cheap.
            sourceSize: Qt.size(width, height)
            asynchronous: false
            cache: false
            smooth: true
            mipmap: true
        }
    }
    Component {
        id: animatedImage
        AnimatedImage {
            source: bg.source
            visible: !bg.blur && !bg.graded
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
            smooth: true
        }
    }

    MultiEffect {
        anchors.fill: loader
        source: loader.item
        visible: bg.hasImage && (bg.blur || bg.graded)
        autoPaddingEnabled: false
        blurEnabled: bg.blur
        blur: bg.blurAmount
        blurMax: bg.blurMax
        blurMultiplier: bg.blurMultiplier
        brightness: bg.brightness
        saturation: bg.saturation
        contrast: bg.contrast
    }

    Rectangle {
        anchors.fill: parent
        color: bg.dimColor
        opacity: bg.dimOpacity
        visible: bg.dimOpacity > 0
    }
}
