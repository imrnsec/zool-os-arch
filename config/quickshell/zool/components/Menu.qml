// زول OS — قائمة زول الهرمية (Quickshell) — بديل عن zool-menu (wofi)
// تقرأ نفس شجرة menu.conf عبر: zool-menu --dump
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
    WlrLayershell.namespace: "zool-menu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "menu"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.visible = false }

    property var nodes: []     // كل الصفوف كما جاءت من --dump
    property string route: "root"
    property var routeStack: []

    function titleFor(r) {
        for (const n of nodes) if (n.id === r) return n.label
        return "زول"
    }
    function childrenOf(r) {
        return nodes.filter(n => n.parent === r && n.condOK)
    }

    function reload() { dumpProc.running = true }
    onVisibleChanged: {
        if (visible) { route = "root"; routeStack = []; reload() }
        else { Item0.focus = false }
    }

    Process {
        id: dumpProc
        command: ["zool-menu", "--dump"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.split("\n")) {
                    if (!line) continue
                    const p = line.split("\t")
                    if (p.length < 6) continue
                    list.push({ id: p[0], parent: p[1], icon: p[2], label: p[3], action: p[4], condOK: p[5] === "1" })
                }
                panel.nodes = list
            }
        }
    }

    function enter(node) {
        if (!node.action) {
            panel.routeStack = panel.routeStack.concat([panel.route])
            panel.route = node.id
        } else {
            Quickshell.execDetached(["sh", "-c", node.action])
            panel.visible = false
        }
    }
    function back() {
        if (panel.routeStack.length === 0) { panel.visible = false; return }
        panel.route = panel.routeStack[panel.routeStack.length - 1]
        panel.routeStack = panel.routeStack.slice(0, -1)
    }

    Item {
        id: Item0
        anchors.fill: parent
        focus: panel.visible
        Keys.onEscapePressed: panel.back()
    }

    MouseArea { anchors.fill: parent; onClicked: panel.visible = false }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 160
        width: 460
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

            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                Text { text: panel.titleFor(panel.route); color: Theme.gold; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 19; Layout.fillWidth: true }
                Text { visible: panel.route !== "root"; text: "‹ رجوع"; color: Theme.sandDim; font.pixelSize: 13
                    MouseArea { anchors.fill: parent; onClicked: panel.back() } }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: panel.childrenOf(panel.route)
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        radius: 12
                        color: hov.hovered ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.12) : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            layoutDirection: Qt.RightToLeft
                            spacing: 12
                            Text { text: modelData.label; color: Theme.sand; font.pixelSize: 15; font.family: Theme.fontUI; Layout.fillWidth: true }
                            Text { visible: !modelData.action; text: "‹"; color: Theme.sandDim; font.pixelSize: 15 }
                        }
                        MouseArea { id: hov; property bool hovered: false; anchors.fill: parent; hoverEnabled: true
                            onEntered: hovered = true; onExited: hovered = false
                            onClicked: panel.enter(modelData) }
                    }
                }
            }
        }
    }
}
