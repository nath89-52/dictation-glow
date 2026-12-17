import QtQuick

// The entry's face: only the icon. The shell draws the pill around it.
// It also does two jobs for the service: its presence is what makes the shell start
// Service.qml, and it hands the service the shell's theme (host.theme), which a plugin
// can not import by itself. The icon lights up while the glow is showing, and a click
// switches the "Test animation" setting on and off.
Item {
    id: root

    required property var host

    readonly property string tip: "Dictation Glow"
    readonly property var service: root.host.service
    readonly property bool lit: root.service ? root.service.active : false

    implicitWidth: 18
    implicitHeight: 18

    Component.onCompleted: console.log("voiceglow: bar entry up, service =", root.service,
        "setSetting =", typeof root.host.setSetting)
    onServiceChanged: console.log("voiceglow: bar entry sees service =", root.service)

    Binding {
        target: root.service
        property: "theme"
        value: root.host.theme
        when: root.service !== null && root.service !== undefined
    }

    Text {
        anchors.centerIn: parent
        text: "graphic_eq"
        font.family: root.host.theme.iconFont
        font.pixelSize: 18
        color: root.lit ? root.host.theme.accentCyan : root.host.bar.ink
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.host.setSetting)
                root.host.setSetting("preview", !(root.host.settings.preview === true))
        }
    }
}
