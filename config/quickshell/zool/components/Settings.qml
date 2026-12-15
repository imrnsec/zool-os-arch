// زول OS — نافذة الإعدادات (Quickshell)
// تُفتح من زر الترس في لوحة الإعدادات السريعة، أو: qs -c zool ipc call settings show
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
    WlrLayershell.namespace: "zool-settings"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    IpcHandler {
        target: "settings"
        function toggle(): void { panel.visible = !panel.visible }
        function show(): void { panel.visible = true }
        function hide(): void { panel.visible = false }
    }

    HyprlandFocusGrab { windows: [panel]; active: panel.visible; onCleared: panel.visible = false }
    Item { anchors.fill: parent; focus: panel.visible; Keys.onEscapePressed: panel.visible = false }
    MouseArea { anchors.fill: parent; onClicked: panel.visible = false }

    property int page: 0
    readonly property var pageNames: ["المظهر والسمات", "الشبكة", "البلوتوث", "الصوت", "العرض والسطوع", "اللغة", "حول النظام"]
    readonly property var pageIcons: [Icons.sun, Icons.wifi, Icons.bluetooth, Icons.speakerHigh, Icons.gear, Icons.search, Icons.gear]

    property string currentTheme: ""
    property var themeList: []
    readonly property var themeLabels: ({
        "turath": "تراث", "khartoum": "خرطوم", "mroe": "رمال مروي",
        "nile-night": "ليل النيل", "kush-dawn": "فجر كوش", "jazeera-green": "أخضر الجزيرة"
    })

    function reloadThemes() { themeListProc.running = true; themeCurrentProc.running = true }
    onVisibleChanged: if (visible) reloadThemes()

    Process {
        id: themeListProc
        command: ["zool-theme", "list"]
        stdout: StdioCollector { onStreamFinished: panel.themeList = text.trim().split("\n").filter(s => s.length > 0) }
    }
    Process {
        id: themeCurrentProc
        command: ["zool-theme", "current"]
        stdout: StdioCollector { onStreamFinished: panel.currentTheme = text.trim() }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 980; height: 640
        radius: 22
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.95)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.35)

        MouseArea { anchors.fill: parent; onClicked: {} }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 0
            layoutDirection: Qt.RightToLeft
            spacing: 0

            // ── الشريط الجانبي ──
            Rectangle {
                Layout.preferredWidth: 240
                Layout.fillHeight: true
                color: Qt.rgba(1, 1, 1, 0.03)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4
                    Text { text: "الإعدادات"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20; Layout.bottomMargin: 10 }
                    Repeater {
                        model: panel.pageNames
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            radius: 12
                            color: panel.page === index ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.18) : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                layoutDirection: Qt.RightToLeft
                                spacing: 10
                                Icon { glyph: panel.pageIcons[index]; color: panel.page === index ? Theme.gold : Theme.sandDim; size: 17 }
                                Text { text: modelData; color: panel.page === index ? Theme.sand : Theme.sandDim; font.pixelSize: 14; font.family: Theme.fontUI }
                            }
                            MouseArea { anchors.fill: parent; onClicked: panel.page = index }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Text { text: "Esc للإغلاق"; color: Theme.sandDim; font.pixelSize: 11 }
                }
            }

            // ── المحتوى ──
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // صفحة ٠: المظهر والسمات
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 0
                    Text { text: "المظهر والسمات"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 14
                        columnSpacing: 14
                        layoutDirection: Qt.RightToLeft
                        Repeater {
                            model: panel.themeList
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 110
                                radius: 16
                                color: Qt.rgba(1, 1, 1, 0.05)
                                border.width: modelData === panel.currentTheme ? 2 : 1
                                border.color: modelData === panel.currentTheme ? Theme.gold : Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.2)
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: panel.themeLabels[modelData] || modelData
                                        color: Theme.sand; font.pixelSize: 15; font.family: Theme.fontUI
                                        Layout.alignment: Qt.AlignHCenter
                                    }
                                    Text {
                                        text: modelData === panel.currentTheme ? "مُفعَّل" : "تطبيق"
                                        color: modelData === panel.currentTheme ? Theme.gold : Theme.sandDim
                                        font.pixelSize: 12
                                        Layout.alignment: Qt.AlignHCenter
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        panel.currentTheme = modelData
                                        Quickshell.execDetached(["sh", "-c", "zool-theme set " + modelData + " && command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1"])
                                    }
                                }
                            }
                        }
                    }
                }

                // صفحة ١: الشبكة
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 1
                    Text { text: "الشبكة"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Text { text: "استخدم لوحة الإعدادات السريعة (السوبر+S) لعرض شبكات الواي فاي والاتصال بها."; color: Theme.sandDim; font.pixelSize: 13; wrapMode: Text.WordWrap }
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "فتح محرّر الاتصالات"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
                    }
                }

                // صفحة ٢: البلوتوث
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 2
                    Text { text: "البلوتوث"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "فتح مدير البلوتوث"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["zool-blueman-launch"]) }
                    }
                }

                // صفحة ٣: الصوت
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 3
                    Text { text: "الصوت"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Text { text: "تحكّم كامل في مستوى الصوت ومخارجه متوفر في لوحة الإعدادات السريعة (السوبر+S)."; color: Theme.sandDim; font.pixelSize: 13; wrapMode: Text.WordWrap }
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "فتح مزيج الصوت pavucontrol"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["sh", "-c", "command -v pavucontrol >/dev/null && pavucontrol || true"]) }
                    }
                }

                // صفحة ٤: العرض والسطوع
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 4
                    Text { text: "العرض والسطوع"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    RowLayout {
                        spacing: 10
                        Text { text: "الإضاءة الليلية"; color: Theme.sand; font.pixelSize: 14 }
                        Rectangle {
                            width: 70; height: 36; radius: 12; color: Theme.gold
                            Text { anchors.centerIn: parent; text: "تبديل"; color: Theme.night; font.pixelSize: 13 }
                            MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["sh", "-c", "zool-nightlight toggle"]) }
                        }
                    }
                }

                // صفحة ٥: اللغة
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 5
                    Text { text: "اللغة"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "تبديل عربي ↔ إنجليزي"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["zool-language"]) }
                    }
                }

                // صفحة ٦: حول النظام
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 10
                    visible: panel.page === 6
                    Text { text: "حول النظام"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Text { text: "زول OS — Zool OS"; color: Theme.sand; font.pixelSize: 14 }
                    Text { id: verText; text: "جارٍ القراءة…"; color: Theme.sandDim; font.pixelSize: 13
                        Component.onCompleted: verProc.running = true }
                    Process { id: verProc; command: ["zool-update", "version"]; stdout: StdioCollector { onStreamFinished: verText.text = "النسخة: " + text.trim().substring(0, 8) } }
                }
            }
        }
    }
}
