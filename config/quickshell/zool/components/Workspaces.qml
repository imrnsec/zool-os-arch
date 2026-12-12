// زول OS — نظرة عامة على مساحات العمل (Quickshell، المرحلة ٣)
// تُفتح بـ: السوبر+Tab. غير مُختبَرة على عتاد فعلي.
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
    WlrLayershell.namespace: "zool-workspaces"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "workspaces"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab {
        windows: [panel]
        active: panel.visible
        onCleared: panel.visible = false
    }

    Item {
        anchors.fill: parent
        focus: panel.visible
        Keys.onEscapePressed: panel.visible = false
    }

    MouseArea { anchors.fill: parent; onClicked: panel.visible = false }

    property var wsData: ({})   // id -> [window titles]
    property int activeId: 1

    function reload() { clientsProc.running = true }
    onVisibleChanged: if (visible) reload()

    Process {
        id: clientsProc
        command: ["hyprctl", "-j", "clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {}
                try {
                    const clients = JSON.parse(text)
                    for (const c of clients) {
                        const id = c.workspace && c.workspace.id
                        if (!id || id < 0) continue
                        if (!map[id]) map[id] = []
                        map[id].push(c.title || c.class || "")
                    }
                } catch (e) {}
                panel.wsData = map
            }
        }
    }
    Process {
        id: monProc
        command: ["hyprctl", "-j", "monitors"]
        running: panel.visible
        stdout: StdioCollector {
            onStreamFinished: {
                try { const m = JSON.parse(text); if (m[0]) panel.activeId = m[0].activeWorkspace.id } catch (e) {}
            }
        }
    }

    GridLayout {
        anchors.centerIn: parent
        columns: 3
        rowSpacing: 20
        columnSpacing: 20
        layoutDirection: Qt.RightToLeft

        Repeater {
            model: 6
            delegate: Rectangle {
                property int wsId: index + 1
                property var titles: panel.wsData[wsId] || []
                width: 340; height: 210
                radius: 20
                color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.75)
                border.width: wsId === panel.activeId ? 2 : 1
                border.color: wsId === panel.activeId ? Theme.gold : Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.25)

                Text {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 10
                    text: ["١","٢","٣","٤","٥","٦"][index]
                    color: wsId === panel.activeId ? Theme.gold : Theme.sandDim
                    font.pixelSize: 15
                    font.family: Theme.fontHead
                    font.bold: true
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    anchors.topMargin: 34
                    spacing: 6
                    visible: titles.length > 0
                    Repeater {
                        model: titles.slice(0, 4)
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26
                            radius: 8
                            color: Qt.rgba(1, 1, 1, 0.06)
                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideRight
                                text: modelData
                                color: Theme.sandDim
                                font.pixelSize: 11
                                font.family: Theme.fontUI
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: titles.length === 0
                    text: "+"
                    color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.4)
                    font.pixelSize: 30
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(wsId)])
                        panel.visible = false
                    }
                }
            }
        }
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 36
        text: "السوبر+Tab للتبديل بين المساحات  ·  Esc للإغلاق"
        color: Theme.sandDim
        font.pixelSize: 13
        font.family: Theme.fontUI
    }
}
