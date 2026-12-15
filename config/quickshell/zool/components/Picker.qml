// زول OS — قائمة اختيار عامة (Quickshell) — بديل عام عن wofi --dmenu
// يُستدعى عبر: zool-pick "العنوان" <<< "قائمة الخيارات سطراً سطراً"
// آلية العمل: أمر خارجي (zool-pick) يكتب طلباً في ملف مؤقت، يستدعي
// IPC، وينتظر ظهور ملف الاستجابة الذي تكتبه هذه اللوحة بعد اختيار المستخدم.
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
    WlrLayershell.namespace: "zool-picker"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string promptText: "اختر"
    property var items: []
    property var filtered: []
    property string responsePath: ""

    IpcHandler {
        target: "picker"
        function open(reqPath: string, respPath: string): void {
            panel.responsePath = respPath
            readReqProc.command = ["cat", reqPath]
            readReqProc.running = true
        }
    }

    Process {
        id: readReqProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                panel.promptText = lines[0] || "اختر"
                panel.items = lines.slice(1).filter(s => s.length > 0)
                panel.filtered = panel.items
                panel.visible = true
                query.text = ""
                query.forceActiveFocus()
            }
        }
    }

    function respond(choice) {
        if (panel.responsePath) {
            Quickshell.execDetached(["sh", "-c", "printf '%s' " + JSON.stringify(choice) + " > " + JSON.stringify(panel.responsePath)])
        }
        panel.visible = false
    }
    function applyFilter(q) {
        if (!q) { panel.filtered = panel.items; return }
        const needle = q.toLowerCase()
        panel.filtered = panel.items.filter(s => s.toLowerCase().indexOf(needle) !== -1)
    }

    HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.respond("__CANCELLED__") }
    MouseArea { anchors.fill: parent; onClicked: panel.respond("__CANCELLED__") }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 150
        width: 560
        radius: 24
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.94)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.4)
        implicitHeight: col.implicitHeight + 32
        MouseArea { anchors.fill: parent; onClicked: {} }

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                radius: 23
                color: Qt.rgba(1, 1, 1, 0.07)
                border.width: 1
                border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    layoutDirection: Qt.RightToLeft
                    Icon { glyph: Icons.search; color: Theme.gold; size: 15 }
                    TextInput {
                        id: query
                        Layout.fillWidth: true
                        color: Theme.sand
                        font.pixelSize: 15
                        font.family: Theme.fontUI
                        horizontalAlignment: TextInput.AlignRight
                        Keys.onEscapePressed: panel.respond("__CANCELLED__")
                        Keys.onReturnPressed: if (panel.filtered.length > 0) panel.respond(panel.filtered[0])
                        onTextChanged: panel.applyFilter(text)
                    }
                    Text { text: panel.promptText; color: Theme.sandDim; font.pixelSize: 12 }
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(panel.filtered.length * 42, 420)
                clip: true
                model: panel.filtered
                delegate: Rectangle {
                    width: ListView.view.width
                    height: 40
                    radius: 10
                    color: hov.hovered ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.14) : "transparent"
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        text: modelData
                        color: Theme.sand
                        font.pixelSize: 14
                        font.family: Theme.fontUI
                    }
                    MouseArea { id: hov; property bool hovered: false; anchors.fill: parent; hoverEnabled: true
                        onEntered: hovered = true; onExited: hovered = false
                        onClicked: panel.respond(modelData) }
                }
            }
        }
    }
}
