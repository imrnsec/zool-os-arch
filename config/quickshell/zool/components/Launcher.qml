// زول OS — المُشغِّل (Quickshell، المرحلة ٢) — بديل عن wofi --show drun
// يقرأ ملفات .desktop بأمر shell بسيط بدل الاعتماد على خدمة قد تختلف باختلاف
// إصدار Quickshell. غير مُختبَر على عتاد فعلي.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"

PanelWindow {
    id: panel
    visible: false
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "zool-launcher"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "launcher"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab {
        windows: [panel]
        active: panel.visible
        onCleared: panel.visible = false
    }

    property var apps: []
    property var filtered: apps

    function reload() { appsProc.running = true }
    onVisibleChanged: if (visible) { query.text = ""; reload(); query.forceActiveFocus() }

    // Name<TAB>Exec<TAB>Icon لكل سطر
    Process {
        id: appsProc
        command: ["sh", "-c",
            "for f in /usr/share/applications/*.desktop ~/.local/share/applications/*.desktop; do " +
            "[ -f \"$f\" ] || continue; " +
            "n=$(grep -m1 '^Name=' \"$f\" | cut -d= -f2-); " +
            "e=$(grep -m1 '^Exec=' \"$f\" | cut -d= -f2- | sed 's/%[a-zA-Z]//g'); " +
            "i=$(grep -m1 '^Icon=' \"$f\" | cut -d= -f2-); " +
            "nk=$(grep -m1 '^NoDisplay=true' \"$f\"); " +
            "[ -z \"$n\" ] || [ -z \"$e\" ] && continue; " +
            "[ -n \"$nk\" ] && continue; " +
            "printf '%s\\t%s\\t%s\\n' \"$n\" \"$e\" \"$i\"; " +
            "done | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.split("\n")) {
                    if (!line) continue
                    const parts = line.split("\t")
                    if (parts.length >= 2) list.push({ name: parts[0], exec: parts[1], icon: parts[2] || "" })
                }
                panel.apps = list
                panel.filtered = list
            }
        }
    }

    function applyFilter(q) {
        if (!q) { panel.filtered = panel.apps; return }
        const needle = q.toLowerCase()
        panel.filtered = panel.apps.filter(a => a.name.toLowerCase().indexOf(needle) !== -1)
    }

    MouseArea {
        anchors.fill: parent
        onClicked: panel.visible = false
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 140
        width: 640
        radius: 26
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.92)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.4)
        height: col.implicitHeight + 32
        MouseArea { anchors.fill: parent; onClicked: {} } // يمنع إغلاق اللوحة عند النقر داخلها

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                radius: 24
                color: Qt.rgba(1, 1, 1, 0.07)
                border.width: 1
                border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    layoutDirection: Qt.RightToLeft
                    Text { text: "🔍"; color: Theme.gold; font.pixelSize: 16 }
                    TextInput {
                        id: query
                        Layout.fillWidth: true
                        color: Theme.sand
                        font.pixelSize: 16
                        font.family: Theme.fontUI
                        horizontalAlignment: TextInput.AlignRight
                        focus: true
                        Keys.onEscapePressed: panel.visible = false
                        Keys.onReturnPressed: {
                            if (panel.filtered.length > 0) {
                                Quickshell.execDetached(["sh", "-c", panel.filtered[0].exec])
                                panel.visible = false
                            }
                        }
                        onTextChanged: panel.applyFilter(text)
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 5
                rowSpacing: 10
                columnSpacing: 10
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: panel.filtered.slice(0, 20)
                    delegate: Rectangle {
                        Layout.preferredWidth: 112
                        Layout.preferredHeight: 92
                        radius: 16
                        color: hover.hovered ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.16) : Qt.rgba(1, 1, 1, 0.04)
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "▦"; font.pixelSize: 26; color: Theme.goldLight; Layout.alignment: Qt.AlignHCenter }
                            Text {
                                text: modelData.name
                                color: Theme.sand
                                font.pixelSize: 11
                                font.family: Theme.fontUI
                                Layout.alignment: Qt.AlignHCenter
                                Layout.maximumWidth: 100
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                        MouseArea {
                            id: hover
                            property bool hovered: false
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: hovered = true
                            onExited: hovered = false
                            onClicked: { Quickshell.execDetached(["sh", "-c", modelData.exec]); panel.visible = false }
                        }
                    }
                }
            }
        }
    }
}
