// زول OS — قائمة الطاقة (Quickshell، المرحلة ٢) — بديل عن zool-power (wofi)
// نفس الإجراءات الموجودة في bin/zool-power. غير مُختبَرة على عتاد فعلي.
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
    WlrLayershell.namespace: "zool-powermenu"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "powermenu"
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
        Keys.onEscapePressed: panel.visible = false
        focus: panel.visible
    }

    MouseArea { anchors.fill: parent; onClicked: panel.visible = false }

    RowLayout {
        anchors.centerIn: parent
        spacing: 18

        Repeater {
            model: [
                { name: "قفل", key: "L", icon: Icons.lock, cmd: ["zool-lock"], danger: false },
                { name: "سكون", key: "S", icon: Icons.moon, cmd: ["systemctl", "suspend"], danger: false },
                { name: "إعادة التشغيل", key: "R", icon: Icons.arrowClockwise, cmd: ["systemctl", "reboot"], danger: false, selected: true },
                { name: "تسجيل الخروج", key: "O", icon: Icons.signOut, cmd: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit"], danger: false },
                { name: "إيقاف التشغيل", key: "P", icon: Icons.powerOff, cmd: ["systemctl", "poweroff"], danger: true }
            ]
            delegate: Rectangle {
                width: 150; height: 170
                radius: 24
                color: modelData.danger ? Qt.rgba(Theme.terracotta.r, Theme.terracotta.g, Theme.terracotta.b, 0.18)
                                         : Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.85)
                border.width: modelData.selected ? 2 : 1
                border.color: modelData.selected ? Theme.gold : Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.25)
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    Icon { glyph: modelData.icon; size: 32; Layout.alignment: Qt.AlignHCenter
                        color: modelData.danger ? Theme.terracotta : Theme.sand }
                    Text { text: modelData.name; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.alignment: Qt.AlignHCenter }
                    Text { text: modelData.key; color: Theme.sandDim; font.pixelSize: 11; font.family: Theme.fontMono; Layout.alignment: Qt.AlignHCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { Quickshell.execDetached(modelData.cmd); panel.visible = false }
                }
            }
        }
    }
}
