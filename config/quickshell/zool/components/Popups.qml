// زول OS — التقويم ومشغّل الوسائط والصينية (Quickshell، المرحلة ٤)
// شبكة الأيام ميلادية حقيقية (حساب JS قياسي)؛ الهجري يُعرَض لليوم الحالي فقط
// عبر zool-prayer hijri (تفادياً لتكرار حساب التقويم الهجري بمنطق منفصل).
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
    implicitWidth: 460
    implicitHeight: 560
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "zool-popups"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    IpcHandler {
        target: "calendar"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.visible = false }

    readonly property var arabicDigits: ["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"]
    function ar(n) { return Prefs.arabicNumerals ? String(n).replace(/[0-9]/g, d => arabicDigits[+d]) : String(n) }

    property date shownMonth: new Date()
    property string hijriToday: ""
    property var days: []

    function buildGrid() {
        const y = shownMonth.getFullYear(), m = shownMonth.getMonth()
        const first = new Date(y, m, 1)
        // الأسبوع يبدأ سبتاً: تحويل getDay() (0=أحد) إلى عمود بداية من السبت
        const startCol = (first.getDay() + 1) % 7
        const daysInMonth = new Date(y, m + 1, 0).getDate()
        const today = new Date()
        const list = []
        for (let i = 0; i < startCol; i++) list.push({ g: "", today: false })
        for (let d = 1; d <= daysInMonth; d++) {
            const isToday = d === today.getDate() && m === today.getMonth() && y === today.getFullYear()
            list.push({ g: ar(d), today: isToday })
        }
        panel.days = list
    }
    Component.onCompleted: buildGrid()
    onVisibleChanged: if (visible) { buildGrid(); if (Prefs.hijri) hijriProc.running = true; playerProc.running = true }

    Process {
        id: hijriProc
        command: ["zool-prayer", "hijri"]
        stdout: StdioCollector { onStreamFinished: { try { panel.hijriToday = JSON.parse(text).text || "" } catch (e) {} } }
    }

    // ── مشغّل الوسائط عبر playerctl ──
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaStatus: ""
    Process {
        id: playerProc
        command: ["sh", "-c", "playerctl metadata --format '{{title}}\t{{artist}}\t{{status}}' 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("\t")
                panel.mediaTitle = p[0] || "لا يوجد تشغيل"
                panel.mediaArtist = p[1] || ""
                panel.mediaStatus = p[2] || ""
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        // ── التقويم ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: calCol.implicitHeight + 32
            radius: 24
            color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.9)
            border.width: 1
            border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.35)
            ColumnLayout {
                id: calCol
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: Qt.RightToLeft
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: Qt.formatDate(panel.shownMonth, "MMMM yyyy")
                            color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 18
                        }
                        Text { visible: Prefs.hijri; text: panel.hijriToday; color: Theme.goldLight; font.pixelSize: 12; font.family: Theme.fontUI }
                    }
                    Item { Layout.fillWidth: true }
                    Text { text: "‹"; color: Theme.sand; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; onClicked: { panel.shownMonth = new Date(panel.shownMonth.getFullYear(), panel.shownMonth.getMonth() + 1, 1); panel.buildGrid() } } }
                    Text { text: "›"; color: Theme.sand; font.pixelSize: 18
                        MouseArea { anchors.fill: parent; onClicked: { panel.shownMonth = new Date(panel.shownMonth.getFullYear(), panel.shownMonth.getMonth() - 1, 1); panel.buildGrid() } } }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    rowSpacing: 4
                    columnSpacing: 4
                    layoutDirection: Qt.RightToLeft
                    Repeater {
                        model: ["سبت","أحد","اثنين","ثلاثاء","أربعاء","خميس","جمعة"]
                        delegate: Text { Layout.preferredWidth: 46; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.sandDim; font.pixelSize: 11 }
                    }
                    Repeater {
                        model: panel.days
                        delegate: Rectangle {
                            Layout.preferredWidth: 46; Layout.preferredHeight: 40
                            radius: 10
                            color: modelData.today ? Theme.gold : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: modelData.g
                                color: modelData.today ? Theme.night : Theme.sand
                                font.pixelSize: 14
                            }
                        }
                    }
                }
            }
        }

        // ── مشغّل الوسائط ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: medCol.implicitHeight + 28
            radius: 24
            color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.9)
            border.width: 1
            border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
            ColumnLayout {
                id: medCol
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                RowLayout {
                    layoutDirection: Qt.RightToLeft
                    spacing: 12
                    ColumnLayout {
                        spacing: 2
                        Text { text: panel.mediaTitle; color: Theme.sand; font.pixelSize: 15; elide: Text.ElideRight; Layout.maximumWidth: 320 }
                        Text { text: panel.mediaArtist; color: Theme.sandDim; font.pixelSize: 12 }
                    }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 20
                    Icon { glyph: Icons.arrowClockwise; color: Theme.sand; size: 18
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["playerctl", "previous"]) } }
                    Rectangle {
                        width: 44; height: 44; radius: 22; color: Theme.gold
                        Icon { anchors.centerIn: parent; glyph: panel.mediaStatus === "Playing" ? Icons.power : Icons.sun; color: Theme.night; size: 18 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["playerctl", "play-pause"]) }
                    }
                    Icon { glyph: Icons.arrowClockwise; color: Theme.sand; size: 18
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["playerctl", "next"]) } }
                }
            }
        }

        // ── صينية سريعة ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 22
            color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.9)
            border.width: 1
            border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2
                Repeater {
                    model: [
                        { name: "إعدادات الشبكة", icon: Icons.wifi, cmd: ["nm-connection-editor"] },
                        { name: "البلوتوث", icon: Icons.bluetooth, cmd: ["zool-blueman-launch"] },
                        { name: "الحافظة والرموز", icon: Icons.search, cmd: ["qs", "-c", "zool", "ipc", "call", "tools", "toggle"] },
                        { name: "كتم كل الإشعارات", icon: Icons.bellSimple, cmd: ["qs", "-c", "zool", "ipc", "call", "notifications", "dismissAll"] }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 12
                        color: hov.hovered ? Qt.rgba(1,1,1,0.06) : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            layoutDirection: Qt.RightToLeft
                            spacing: 12
                            Icon { glyph: modelData.icon; color: Theme.sand; size: 18 }
                            Text { text: modelData.name; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.fillWidth: true }
                        }
                        MouseArea { id: hov; property bool hovered: false; anchors.fill: parent; hoverEnabled: true
                            onEntered: hovered = true; onExited: hovered = false
                            onClicked: { Quickshell.execDetached(modelData.cmd); panel.visible = false } }
                    }
                }
            }
        }
    }
}
