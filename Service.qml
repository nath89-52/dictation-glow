import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Voice glow: a Gemini-style glow while hyprwhspr listens.
//
// hyprwhspr writes two files into $XDG_RUNTIME_DIR/hyprwhspr/ only while it records:
//   recording_status   present = recording
//   audio_level        a number from 0.000 to 1.000 (the mic level)
// This service polls them, and draws a click-through overlay on every screen:
//   style "outline"  a soft gradient ring around the screen edge, slowly turning (default)
//   style "bottom"   blurry blobs rising from the bottom edge
QtObject {
    id: root

    required property var host

    readonly property var cfg: root.host.settings
    readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/run/user/1000") + "/hyprwhspr"

    Component.onCompleted: console.log("voiceglow: service started on", Quickshell.screens.length, "screen(s)")

    // ===== state =====
    property bool recording: false
    property real fileLevel: 0
    property int tick: 0

    readonly property bool preview: root.cfg.preview === true
    readonly property bool active: root.recording || root.preview
    readonly property real sens: Math.max(1, Number(root.cfg.sensitivity) || 4)

    readonly property bool outline: root.cfg.style !== "bottom"
    readonly property real thick: Math.max(2, Math.min(40, Number(root.cfg.thickness) || 8))
    readonly property real corner: Math.max(0, Math.min(80, Number(root.cfg.radius) || 0))
    readonly property real glowHeight: Math.max(120, Math.min(480, Number(root.cfg.size) || 240))

    // 0 -> 1, eased, drives the fade in and out.
    property real fade: root.active ? 1 : 0
    Behavior on fade {
        NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
    }

    // The voice level, 0 -> 1. In test mode it is faked.
    readonly property real previewLevel: 0.25 + 0.2 * Math.abs(Math.sin(root.tick * 0.17)) + 0.12 * Math.sin(root.tick * 0.61 + 1)
    readonly property real targetLevel: root.preview ? root.previewLevel : Math.min(1, root.fileLevel * root.sens)
    property real level: root.targetLevel
    Behavior on level {
        NumberAnimation {
            duration: 190
            easing.type: Easing.OutCubic
        }
    }

    // The turning of the ring, in degrees.
    property real spin: 0
    NumberAnimation on spin {
        from: 0
        to: 360
        duration: 9000
        loops: Animation.Infinite
        running: root.fade > 0.003
    }

    // ===== colours =====
    readonly property var gemini: ["#4285f4", "#9b72cb", "#d96570", "#f9ab00"]

    // The shell's theme. A plugin can not import the shell's modules, so Bar.qml hands it
    // in (host.theme); until then, or without a bar entry, the glow uses the Gemini colours.
    property var theme: null

    function hex(v, fallback) {
        return (typeof v === "string" && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(v.trim())) ? v.trim() : fallback
    }

    readonly property var colorList: {
        const mode = root.cfg.colorMode
        if (mode === "theme" && root.theme) {
            const T = root.theme
            const a = T.accentCyan !== undefined ? T.accentCyan : root.gemini[0]
            const b = T.accentMint !== undefined ? T.accentMint : root.gemini[1]
            const c = T.capLitSoft !== undefined ? T.capLitSoft : root.gemini[2]
            return [a, b, c, Qt.lighter(a, 1.3)]
        }
        if (mode === "custom") {
            return [
                root.hex(root.cfg.color1, root.gemini[0]),
                root.hex(root.cfg.color2, root.gemini[1]),
                root.hex(root.cfg.color3, root.gemini[2]),
                root.hex(root.cfg.color4, root.gemini[3])
            ]
        }
        return root.gemini
    }

    function stopColor(i) {
        const l = root.colorList
        return (l && l.length > 0) ? l[i % l.length] : root.gemini[i % 4]
    }

    // ===== reading hyprwhspr's files =====
    property FileView statusFile: FileView {
        id: statusFile
        path: root.dir + "/recording_status"
        printErrors: false
        onLoaded: {
            const s = text().trim().toLowerCase()
            root.recording = s !== "false" && s !== "0"
        }
        onLoadFailed: root.recording = false
    }

    property FileView levelFile: FileView {
        id: levelFile
        path: root.dir + "/audio_level"
        printErrors: false
        onLoaded: {
            const v = parseFloat(text())
            root.fileLevel = isNaN(v) ? 0 : Math.max(0, Math.min(1, v))
        }
        onLoadFailed: root.fileLevel = 0
    }

    // Slow while idle (just the status file), fast while the glow is showing.
    property Timer poll: Timer {
        interval: root.active ? 45 : 250
        repeat: true
        running: true
        onTriggered: {
            root.tick++
            statusFile.reload()
            if (root.recording)
                levelFile.reload()
        }
    }

    // ===== the glow: one click-through overlay per screen =====
    property Variants windows: Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            visible: root.fade > 0.003
            color: "transparent"
            anchors {
                left: true
                right: true
                bottom: true
                top: root.outline
            }
            implicitHeight: root.glowHeight
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "sekaipop-voiceglow"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}   // empty: every click goes through

            // ===== style "outline": a soft ring around the screen edge =====
            Item {
                id: outlineStage
                anchors.fill: parent
                visible: root.outline
                // Keep the outline atmospheric: a broad, low-opacity halo
                // instead of a bright, sharply defined neon strip.
                opacity: root.fade * (0.34 + 0.34 * root.level)

                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 0.82
                    blurMax: 72
                }

                // The ring's shape: only its alpha is used, as a mask.
                Item {
                    id: ringMask
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: root.corner
                        // A slightly slimmer source produces a softer halo
                        // once the layer blur is applied.
                        border.width: root.thick * (0.72 + 0.32 * root.level)
                        border.color: "black"
                    }
                }

                // The colours, turning round the centre, cut to the ring.
                Item {
                    id: ringColors
                    anchors.fill: parent

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: ringMask
                    }

                    Shape {
                        anchors.fill: parent

                        ShapePath {
                            strokeWidth: -1
                            fillGradient: ConicalGradient {
                                centerX: ringColors.width / 2
                                centerY: ringColors.height / 2
                                angle: root.spin
                                GradientStop { position: 0.0; color: root.stopColor(0) }
                                GradientStop { position: 0.25; color: root.stopColor(1) }
                                GradientStop { position: 0.5; color: root.stopColor(2) }
                                GradientStop { position: 0.75; color: root.stopColor(3) }
                                GradientStop { position: 1.0; color: root.stopColor(0) }
                            }
                            startX: 0
                            startY: 0
                            PathLine { x: ringColors.width; y: 0 }
                            PathLine { x: ringColors.width; y: ringColors.height }
                            PathLine { x: 0; y: ringColors.height }
                            PathLine { x: 0; y: 0 }
                        }
                    }
                }
            }

            // ===== style "bottom": blurry blobs rising from the bottom edge =====
            Item {
                id: stage
                anchors.fill: parent
                visible: !root.outline
                // The blobs overlap into a misty wash rather than solid discs.
                opacity: root.fade * 0.72

                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 104
                }

                Repeater {
                    model: root.colorList

                    delegate: Rectangle {
                        id: blob
                        required property var modelData
                        required property int index
                        readonly property int count: Math.max(1, root.colorList.length)

                        property real phase: blob.index * 1.7
                        NumberAnimation on phase {
                            from: blob.index * 1.7
                            to: blob.index * 1.7 + Math.PI * 2
                            duration: 5200 + blob.index * 1900
                            loops: Animation.Infinite
                            running: root.fade > 0.003 && !root.outline
                        }

                        width: stage.width * 0.58
                        height: stage.height * (0.34 + 0.78 * root.level)
                        radius: height / 2
                        color: blob.modelData
                        opacity: 0.58
                        x: stage.width * (blob.index + 0.5) / blob.count - width / 2
                           + Math.sin(blob.phase) * stage.width * 0.10 * (0.5 + root.level)
                        y: stage.height - height * 0.55
                    }
                }
            }
        }
    }
}
