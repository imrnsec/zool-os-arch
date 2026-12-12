// زول OS — الحافظة ولوحة الرموز التعبيرية (Quickshell، المرحلة ٤)
// الحافظة تقرأ من cliphist الحقيقي (نفس الأداة المستخدمة في SUPER+C حالياً).
// غير مُختبَرة على عتاد فعلي.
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
    anchors { top: true; right: true }
    margins { top: 68; right: 24 }
    implicitWidth: 420
    implicitHeight: 540
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "zool-tools"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "tools"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.visible = false }

    property var clips: []
    function reload() { clipProc.running = true }
    onVisibleChanged: if (visible) reload()

    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t")
                    if (tab === -1) continue
                    list.push({ id: line.slice(0, tab), text: line.slice(tab + 1).slice(0, 200) })
                }
                panel.clips = list
            }
        }
    }

    function pickClip(entryId) {
        Quickshell.execDetached(["sh", "-c", "cliphist decode <<< " + JSON.stringify(entryId) + " | wl-copy"])
        panel.visible = false
    }

    Rectangle {
        anchors.fill: parent
        radius: 26
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.92)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.4)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                Text { text: "سجل الحافظة"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 18 }
                Item { Layout.fillWidth: true }
                Text { text: "مسح الكل"; color: Theme.sandDim; font.pixelSize: 12
                    MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["cliphist", "wipe"]); panel.reload() } } }
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: 230
                clip: true
                model: panel.clips
                spacing: 6
                delegate: Rectangle {
                    width: ListView.view.width
                    height: 44
                    radius: 12
                    color: hov.hovered ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.12) : Qt.rgba(1,1,1,0.05)
                    Text {
                        anchors.fill: parent
                        anchors.margins: 10
                        text: modelData.text
                        color: Theme.sand
                        font.pixelSize: 13
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignRight
                    }
                    MouseArea { id: hov; property bool hovered: false; anchors.fill: parent; hoverEnabled: true
                        onEntered: hovered = true; onExited: hovered = false
                        onClicked: panel.pickClip(modelData.id) }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Qt.rgba(1,1,1,0.08) }

            Text { text: "رموز سريعة"; color: Theme.sandDim; font.pixelSize: 13; font.family: Theme.fontUI }

            GridLayout {
                Layout.fillWidth: true
                columns: 8
                rowSpacing: 4
                columnSpacing: 4
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: ["😀","😂","🥰","😎","🤲","🙏","👍","❤️","🔥","✨","🌙","⭐","☀️","🐪","📚","💻","🎧","☕","🕌","✅","⚡","🚀","🔒","🤝"]
                    delegate: Rectangle {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        radius: 10
                        color: emHov.hovered ? Qt.rgba(1,1,1,0.08) : "transparent"
                        Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 19 }
                        MouseArea { id: emHov; property bool hovered: false; anchors.fill: parent; hoverEnabled: true
                            onEntered: hovered = true; onExited: hovered = false
                            onClicked: { Quickshell.execDetached(["sh", "-c", "wl-copy " + JSON.stringify(modelData)]); panel.visible = false } }
                    }
                }
            }
        }
    }
}
