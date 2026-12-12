// زول OS — لوحة الإعدادات السريعة (Quickshell، المرحلة ٢)
// تُفتح بـ: السوبر+S (عبر zool-quicksettings-toggle)، أو من لمس البطارية في الشريط.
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
    implicitWidth: 380
    implicitHeight: content.implicitHeight + 32
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "zool-quicksettings"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    IpcHandler {
        target: "quicksettings"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab {
        id: grab
        windows: [panel]
        active: panel.visible
        onCleared: panel.visible = false
    }

    // ── حالة حية: البطارية، الصوت، السطوع ──
    property int batteryPct: 100
    property bool charging: false
    property int volumePct: 50
    property int brightnessPct: 80
    property bool wifiOn: true
    property bool btOn: true
    property bool dndOn: false

    Process {
        id: battProc
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1"]
        running: panel.visible
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines[0]) panel.batteryPct = parseInt(lines[0]) || panel.batteryPct
                panel.charging = (lines[1] || "").indexOf("Charging") !== -1
            }
        }
    }

    function refreshAll() {
        battProc.running = true
        volProc.running = true
        briProc.running = true
    }
    onVisibleChanged: if (visible) refreshAll()

    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/([0-9.]+)/)
                if (m) panel.volumePct = Math.round(parseFloat(m[1]) * 100)
            }
        }
    }
    Process {
        id: briProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(\"%%\",\"\",$4); print $4}'"]
        stdout: StdioCollector {
            onStreamFinished: { const v = parseInt(text); if (!isNaN(v)) panel.brightnessPct = v }
        }
    }

    Rectangle {
        id: content
        anchors.fill: parent
        anchors.margins: 16
        radius: 26
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.9)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.4)
        implicitHeight: col.implicitHeight + 32

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            // ── الرأس ──
            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                Text {
                    text: (panel.charging ? "⚡ " : "🔋 ") + panel.batteryPct + "%"
                    color: Theme.sand
                    font.family: Theme.fontUI
                    font.pixelSize: 15
                }
                Item { Layout.fillWidth: true }
                RowLayout {
                    spacing: 10
                    Icon { glyph: Icons.gear; color: Theme.sand; size: 17
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["zool-settings"]); panel.visible = false } } }
                    Icon { glyph: Icons.camera; color: Theme.sand; size: 17
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["zool-screenshot", "region"]); panel.visible = false } } }
                    Icon { glyph: Icons.powerOff; color: Theme.terracotta; size: 17
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["zool-power"]); panel.visible = false } } }
                }
            }

            // ── الصفوف ٢×٢ ──
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 10
                columnSpacing: 10
                layoutDirection: Qt.RightToLeft

                Repeater {
                    model: [
                        { name: "واي فاي", icon: Icons.wifi, on: panel.wifiOn, cmd: "nmcli radio wifi" },
                        { name: "بلوتوث", icon: Icons.bluetooth, on: panel.btOn, cmd: "zool-blueman-launch" },
                        { name: "عدم الإزعاج", icon: Icons.moon, on: panel.dndOn, cmd: "qs -c zool ipc call notifications toggleDnd" },
                        { name: "الإضاءة الليلية", icon: Icons.sun, on: false, cmd: "zool-nightlight toggle" }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68
                        radius: 16
                        color: modelData.on ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.18)
                                             : Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1
                        border.color: modelData.on ? Theme.gold : Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 4
                            Icon { glyph: modelData.icon; color: modelData.on ? Theme.gold : Theme.sandDim; size: 22; Layout.alignment: Qt.AlignHCenter }
                            Text { text: modelData.name; color: Theme.sand; font.pixelSize: 12; font.family: Theme.fontUI; Layout.alignment: Qt.AlignHCenter }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (index === 0) panel.wifiOn = !panel.wifiOn
                                else if (index === 1) panel.btOn = !panel.btOn
                                else if (index === 2) panel.dndOn = !panel.dndOn
                                Quickshell.execDetached(["sh", "-c", modelData.cmd])
                            }
                        }
                    }
                }
            }

            // ── السلايدرات ──
            Repeater {
                model: [
                    { label: "مستوى الصوت", val: panel.volumePct, kind: "vol" },
                    { label: "السطوع", val: panel.brightnessPct, kind: "bri" }
                ]
                delegate: ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        layoutDirection: Qt.RightToLeft
                        Text { text: modelData.label; color: Theme.sandDim; font.pixelSize: 12; font.family: Theme.fontUI }
                        Item { Layout.fillWidth: true }
                        Text { text: modelData.val + "%"; color: Theme.sandDim; font.pixelSize: 12 }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 10
                        radius: 5
                        color: Qt.rgba(1, 1, 1, 0.08)
                        Rectangle {
                            width: parent.width * (modelData.val / 100)
                            height: parent.height
                            radius: 5
                            color: Theme.gold
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: (mouse) => {
                                const pct = Math.round(100 * mouse.x / width)
                                if (modelData.kind === "vol") {
                                    panel.volumePct = pct
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                                } else {
                                    panel.brightnessPct = pct
                                    Quickshell.execDetached(["brightnessctl", "set", pct + "%"])
                                }
                            }
                        }
                    }
                }
            }

            // ── ملف الطاقة ──
            RowLayout {
                Layout.fillWidth: true
                layoutDirection: Qt.RightToLeft
                spacing: 6
                property int active: 1
                Repeater {
                    model: ["توفير", "متوازن", "أداء عالٍ"]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: 10
                        property var profiles: ["power-saver", "balanced", "performance"]
                        color: index === parent.active ? Theme.gold : Qt.rgba(1, 1, 1, 0.06)
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: 12
                            font.family: Theme.fontUI
                            color: index === parent.active ? Theme.night : Theme.sandDim
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                parent.parent.active = index
                                Quickshell.execDetached(["sh", "-c", "powerprofilesctl set " + profiles[index] + " 2>/dev/null"])
                            }
                        }
                    }
                }
            }
        }
    }

    // يغلق عند النقر خارج اللوحة (نافذة شفافة كاملة الشاشة خلف اللوحة فقط أثناء الظهور لا تُستخدم هنا
    // لتبسيط المرحلة الأولى؛ HyprlandFocusGrab أعلاه يتكفّل بالإغلاق عند فقد التركيز)
}
