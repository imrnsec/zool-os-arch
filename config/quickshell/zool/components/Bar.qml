// زول OS — "الجزيرة العائمة": الشريط العلوي بـ Quickshell
// المرحلة الأولى من استبدال Waybar — يطابق لوحة Main.dc.html في التصميم.
// غير مُختبَر على عتاد فعلي: لا يوجد وقت تشغيل Quickshell في بيئة البناء هذه.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    margins { top: 10; left: 10; right: 10 }
    implicitHeight: 52
    color: "transparent"
    exclusiveZone: 62
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "zool-bar"

    // ── الوقت والتاريخ ──
    readonly property var arabicDigits: ["٠","١","٢","٣","٤","٥","٦","٧","٨","٩"]
    function toArabicDigits(n) {
        return String(n).replace(/[0-9]/g, d => arabicDigits[+d])
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const t = Qt.formatTime(new Date(), "hh:mm")
            clockText.text = Prefs.arabicNumerals ? toArabicDigits(t) : t
        }
    }

    Process {
        id: hijriProc
        command: ["zool-prayer", "hijri"]
        running: Prefs.hijri
        stdout: SplitParser {
            onRead: data => {
                try {
                    const j = JSON.parse(data)
                    hijriText.text = j.text || ""
                } catch (e) {}
            }
        }
    }
    Timer { interval: 600000; running: Prefs.hijri; repeat: true; onTriggered: hijriProc.running = true }

    Process {
        id: prayerProc
        command: ["zool-prayer", "waybar"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    const j = JSON.parse(data)
                    prayerText.text = j.text || ""
                } catch (e) {}
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: prayerProc.running = true }

    // ── مساحات العمل عبر hyprctl ──
    property var workspaceIds: []
    property int activeWorkspace: 1
    Process {
        id: wsProc
        command: ["hyprctl", "-j", "monitors"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const mons = JSON.parse(text)
                    if (mons && mons[0]) bar.activeWorkspace = mons[0].activeWorkspace.id
                } catch (e) {}
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: wsProc.running = true }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
        border.width: 1
        border.color: Qt.rgba(Theme.sand.r, Theme.sand.g, Theme.sand.b, 0.2)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            layoutDirection: Qt.RightToLeft
            spacing: 14

            // ── يمين: الشعار ──
            Text {
                text: "زول"
                color: Theme.gold
                font.family: Theme.fontHead
                font.bold: true
                font.pixelSize: 16
                MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["zool-menu"]) }
            }

            Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.topMargin: 10; Layout.bottomMargin: 10; color: Qt.rgba(1,1,1,0.12) }

            // ── مساحات العمل: نقاط بالأرقام العربية ──
            RowLayout {
                spacing: 6
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        property int wsId: index + 1
                        width: 26; height: 26; radius: 13
                        color: bar.activeWorkspace === wsId ? Theme.gold : "transparent"
                        border.width: 1
                        border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.35)
                        Text {
                            anchors.centerIn: parent
                            text: bar.toArabicDigits(wsId)
                            color: bar.activeWorkspace === wsId ? Theme.night : Theme.sandDim
                            font.pixelSize: 13
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(wsId)])
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // ── الوسط: الساعة والتاريخ والصلاة ──
            ColumnLayout {
                spacing: 0
                MouseArea {
                    anchors.fill: parent
                    onClicked: Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "calendar", "toggle"])
                }
                Text {
                    id: clockText
                    Layout.alignment: Qt.AlignHCenter
                    color: Theme.sand
                    font.family: Theme.fontHead
                    font.bold: true
                    font.pixelSize: 18
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10
                    Text { id: hijriText; visible: Prefs.hijri; color: Theme.goldLight; font.family: Theme.fontUI; font.pixelSize: 11 }
                    Text { id: prayerText; color: Theme.tealLight; font.family: Theme.fontUI; font.pixelSize: 11 }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.topMargin: 10; Layout.bottomMargin: 10; color: Qt.rgba(1,1,1,0.12) }

            // ── يسار: الإشعارات والإعدادات السريعة وزر الطاقة ──
            RowLayout {
                spacing: 14
                Icon {
                    glyph: Icons.bellSimple; color: Theme.sand; size: 17
                    MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "notifications", "toggle"]) }
                }
                Icon {
                    glyph: Icons.gear; color: Theme.sand; size: 17
                    MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "quicksettings", "toggle"]) }
                }
                Icon {
                    glyph: Icons.powerOff; color: Theme.terracotta; size: 18
                    MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["qs", "-c", "zool", "ipc", "call", "powermenu", "toggle"]) }
                }
            }
        }
    }
}
