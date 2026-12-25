// زول OS — لوحة الإعدادات السريعة (Quickshell)
// تُفتح بـ: السوبر+S، أو من لمس زر الترس في الشريط.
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
    property bool wifiExpanded: false
    property var wifiNetworks: []
    property string connectingTo: ""
    property string wifiError: ""
    property bool btExpanded: false
    property var btDevices: []
    property string btBusyMac: ""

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
        wifiStatusProc.running = true
        btStatusProc.running = true
    }
    onVisibleChanged: if (visible) refreshAll(); else { panel.wifiExpanded = false; panel.btExpanded = false }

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
    Process {
        id: wifiStatusProc
        command: ["sh", "-c", "nmcli radio wifi"]
        stdout: StdioCollector { onStreamFinished: panel.wifiOn = text.trim() === "enabled" }
    }
    Process {
        id: btStatusProc
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off"]
        stdout: StdioCollector { onStreamFinished: panel.btOn = text.trim() === "on" }
    }

    // ── شبكات الواي فاي ──
    function scanWifi() { wifiScanProc.running = true }
    Process {
        id: wifiScanProc
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}
                const list = []
                for (const line of text.split("\n")) {
                    if (!line) continue
                    const parts = line.split(":")
                    const inUse = parts[0] === "*"
                    const ssid = parts[1]
                    const signal = parseInt(parts[2]) || 0
                    const sec = parts.slice(3).join(":")
                    if (!ssid || seen[ssid]) continue
                    seen[ssid] = true
                    list.push({ ssid, signal, secured: sec !== "" && sec !== "--", inUse })
                }
                list.sort((a, b) => b.signal - a.signal)
                panel.wifiNetworks = list
            }
        }
    }
    Process {
        id: wifiConnectProc
        property string targetSsid: ""
        stdout: StdioCollector {
            onStreamFinished: { panel.connectingTo = ""; panel.scanWifi() }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0) panel.wifiError = "تعذّر الاتصال بـ " + wifiConnectProc.targetSsid
                panel.connectingTo = ""
            }
        }
    }
    function connectWifi(ssid, password) {
        panel.wifiError = ""
        panel.connectingTo = ssid
        wifiConnectProc.targetSsid = ssid
        const cmd = password
            ? ["nmcli", "dev", "wifi", "connect", ssid, "password", password]
            : ["nmcli", "dev", "wifi", "connect", ssid]
        wifiConnectProc.command = cmd
        wifiConnectProc.running = true
    }

    // ── أجهزة البلوتوث ──
    function scanBt() { btScanProc.running = true }
    Process {
        id: btScanProc
        // مسح لمدة قصيرة + قائمة الأجهزة المعروفة والمتصلة حالياً معاً
        command: ["sh", "-c",
            "bluetoothctl --timeout 4 scan on >/dev/null 2>&1; " +
            "bluetoothctl devices; echo '---PAIRED---'; bluetoothctl devices Paired 2>/dev/null; " +
            "echo '---CONNECTED---'; bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split(/---PAIRED---|---CONNECTED---/)
                const all = sections[0] || ""
                const paired = sections[1] || ""
                const connected = sections[2] || ""
                function macsOf(block) {
                    const s = {}
                    for (const line of block.split("\n")) {
                        const m = line.match(/Device\s+([0-9A-Fa-f:]{17})/)
                        if (m) s[m[1]] = true
                    }
                    return s
                }
                const pairedSet = macsOf(paired)
                const connectedSet = macsOf(connected)
                const list = []
                const seen = {}
                for (const line of all.split("\n")) {
                    const m = line.match(/Device\s+([0-9A-Fa-f:]{17})\s+(.*)$/)
                    if (!m || seen[m[1]]) continue
                    seen[m[1]] = true
                    list.push({ mac: m[1], name: m[2] || m[1], paired: !!pairedSet[m[1]], connected: !!connectedSet[m[1]] })
                }
                // المتصل أولاً، ثم المقترن، ثم البقية
                list.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
                panel.btDevices = list
            }
        }
    }
    Process {
        id: btActionProc
        property string targetMac: ""
        stdout: StdioCollector { onStreamFinished: { panel.btBusyMac = ""; panel.scanBt() } }
        stderr: StdioCollector { onStreamFinished: panel.btBusyMac = "" }
    }
    function btAction(mac, paired, connected) {
        panel.btBusyMac = mac
        btActionProc.targetMac = mac
        const cmd = connected
            ? ["bluetoothctl", "disconnect", mac]
            : ["sh", "-c", "bluetoothctl pair " + mac + "; bluetoothctl trust " + mac + "; bluetoothctl connect " + mac]
        btActionProc.command = cmd
        btActionProc.running = true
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
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "settings", "show"]); panel.visible = false } } }
                    Icon { glyph: Icons.camera; color: Theme.sand; size: 17
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["zool-screenshot", "region"]); panel.visible = false } } }
                    Icon { glyph: Icons.powerOff; color: Theme.terracotta; size: 17
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "powermenu", "toggle"]); panel.visible = false } } }
                }
            }

            // ── الصفوف ٢×٢ (مخفية أثناء عرض شبكات الواي فاي أو أجهزة البلوتوث) ──
            GridLayout {
                Layout.fillWidth: true
                visible: !panel.wifiExpanded && !panel.btExpanded
                columns: 2
                rowSpacing: 10
                columnSpacing: 10
                layoutDirection: Qt.RightToLeft

                Repeater {
                    model: [
                        { name: "واي فاي", icon: Icons.wifi, on: panel.wifiOn },
                        { name: "بلوتوث", icon: Icons.bluetooth, on: panel.btOn },
                        { name: "عدم الإزعاج", icon: Icons.moon, on: panel.dndOn },
                        { name: "الإضاءة الليلية", icon: Icons.sun, on: false }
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
                                if (index === 0) {
                                    panel.wifiExpanded = true
                                    panel.scanWifi()
                                } else if (index === 1) {
                                    panel.btExpanded = true
                                    if (!panel.btOn) {
                                        panel.btOn = true
                                        Quickshell.execDetached(["sh", "-c", "bluetoothctl power on"])
                                    }
                                    panel.scanBt()
                                } else if (index === 2) {
                                    panel.dndOn = !panel.dndOn
                                    Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "notifications", "toggleDnd"])
                                } else if (index === 3) {
                                    Quickshell.execDetached(["sh", "-c", "zool-nightlight toggle"])
                                }
                            }
                        }
                    }
                }
            }

            // ── قائمة شبكات الواي فاي ──
            ColumnLayout {
                Layout.fillWidth: true
                visible: panel.wifiExpanded
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: Qt.RightToLeft
                    Icon { glyph: Icons.search; color: Theme.sand; size: 15
                        MouseArea { anchors.fill: parent; onClicked: panel.scanWifi() } }
                    Text { text: "الشبكات المتاحة"; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.fillWidth: true }
                    Rectangle {
                        width: 46; height: 26; radius: 13
                        color: panel.wifiOn ? Theme.gold : Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            width: 20; height: 20; radius: 10; y: 3
                            x: panel.wifiOn ? 3 : parent.width - width - 3
                            color: Theme.night
                            Behavior on x { NumberAnimation { duration: 120 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                panel.wifiOn = !panel.wifiOn
                                Quickshell.execDetached(["nmcli", "radio", "wifi", panel.wifiOn ? "on" : "off"])
                                if (panel.wifiOn) panel.scanWifi()
                            }
                        }
                    }
                    Text { text: "‹"; color: Theme.sandDim; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; onClicked: panel.wifiExpanded = false } }
                }

                Text {
                    visible: panel.wifiError.length > 0
                    text: panel.wifiError
                    color: Theme.terracotta
                    font.pixelSize: 12
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 260
                    clip: true
                    spacing: 4
                    model: panel.wifiOn ? panel.wifiNetworks : []
                    delegate: WifiRow {
                        width: ListView.view.width
                        ssid: modelData.ssid
                        signalStrength: modelData.signal
                        secured: modelData.secured
                        inUse: modelData.inUse
                        connecting: panel.connectingTo === modelData.ssid
                        onConnectRequested: (pwd) => panel.connectWifi(modelData.ssid, pwd)
                    }
                }
            }

            // ── قائمة أجهزة البلوتوث ──
            ColumnLayout {
                Layout.fillWidth: true
                visible: panel.btExpanded
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: Qt.RightToLeft
                    Icon { glyph: Icons.search; color: Theme.sand; size: 15
                        MouseArea { anchors.fill: parent; onClicked: panel.scanBt() } }
                    Text { text: "أجهزة البلوتوث"; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.fillWidth: true }
                    Rectangle {
                        width: 46; height: 26; radius: 13
                        color: panel.btOn ? Theme.gold : Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            width: 20; height: 20; radius: 10; y: 3
                            x: panel.btOn ? 3 : parent.width - width - 3
                            color: Theme.night
                            Behavior on x { NumberAnimation { duration: 120 } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                panel.btOn = !panel.btOn
                                Quickshell.execDetached(["sh", "-c", "bluetoothctl power " + (panel.btOn ? "on" : "off")])
                                if (panel.btOn) panel.scanBt(); else panel.btDevices = []
                            }
                        }
                    }
                    Text { text: "‹"; color: Theme.sandDim; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; onClicked: panel.btExpanded = false } }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 260
                    clip: true
                    spacing: 4
                    model: panel.btOn ? panel.btDevices : []
                    delegate: BluetoothRow {
                        width: ListView.view.width
                        mac: modelData.mac
                        name: modelData.name
                        paired: modelData.paired
                        connected: modelData.connected
                        busy: panel.btBusyMac === modelData.mac
                        onActionRequested: panel.btAction(modelData.mac, modelData.paired, modelData.connected)
                    }
                }
            }

            // ── السلايدرات ──
            Repeater {
                model: (panel.wifiExpanded || panel.btExpanded) ? [] : [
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
                visible: !panel.wifiExpanded && !panel.btExpanded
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
}
