// زول OS — نافذة الإعدادات (Quickshell)
// يطابق لوحة التصميم "١٣. تطبيق الإعدادات (Settings — Main & Subpages)":
// شريط جانبي يمين + شبكة بطاقات في الصفحة الرئيسية (مظهر · شبكة · لغة ولوحة مفاتيح)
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
    readonly property var pageNames: ["المظهر والسمات", "الشبكة", "البلوتوث", "الصوت", "العرض والسطوع", "اللغة ولوحة المفاتيح", "مواقيت الصلاة", "حول النظام"]
    readonly property var pageIcons: [Icons.sun, Icons.wifi, Icons.bluetooth, Icons.speakerHigh, Icons.sun, Icons.gear, Icons.moon, Icons.gear]

    property bool btOn: false
    property bool nightlightOn: false

    property string currentTheme: ""
    property var themeList: []
    readonly property var themeLabels: ({
        "turath": "تراث", "khartoum": "خرطوم", "mroe": "رمال مروي",
        "nile-night": "ليل النيل", "kush-dawn": "فجر كوش", "jazeera-green": "أخضر الجزيرة"
    })
    property string effectsMode: "full"   // light|full — "ضبابية النوافذ"
    property string currentLang: "ar"
    property string netStatusLine: ""
    property var netList: []
    property string prayerCity: ""

    function reloadAll() {
        themeListProc.running = true
        themeCurrentProc.running = true
        effectsProc.running = true
        langProc.running = true
        netActiveProc.running = true
        netListProc.running = true
        prayerCityProc.running = true
        btStatusProc.running = true
        nightlightProc.running = true
    }
    onVisibleChanged: if (visible) reloadAll()

    Process { id: themeListProc; command: ["zool-theme", "list"]
        stdout: StdioCollector { onStreamFinished: panel.themeList = text.trim().split("\n").filter(s => s.length > 0) } }
    Process { id: themeCurrentProc; command: ["zool-theme", "current"]
        stdout: StdioCollector { onStreamFinished: panel.currentTheme = text.trim() } }
    Process { id: effectsProc; command: ["zool-effects"]
        stdout: StdioCollector { onStreamFinished: panel.effectsMode = text.trim() || "full" } }
    Process { id: langProc; command: ["zool-language", "get"]
        stdout: StdioCollector { onStreamFinished: panel.currentLang = text.trim() || "ar" } }
    Process {
        id: btStatusProc
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off"]
        stdout: StdioCollector { onStreamFinished: panel.btOn = text.trim() === "on" }
    }
    Process {
        id: nightlightProc
        command: ["sh", "-c", "pgrep -x hyprsunset >/dev/null && echo on || echo off"]
        stdout: StdioCollector { onStreamFinished: panel.nightlightOn = text.trim() === "on" }
    }
    Process {
        id: netActiveProc
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE con show --active 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(s => s.length > 0)
                panel.netStatusLine = lines.length > 0 ? "متصل بالإنترنت" : "غير متصل"
            }
        }
    }
    Process {
        id: netListProc
        command: ["sh", "-c", "nmcli -t -f ACTIVE,NAME,TYPE con show 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = []
                text.trim().split("\n").forEach(l => {
                    if (!l) return
                    const parts = l.split(":")
                    const active = parts[0] === "yes"
                    const name = parts[1] || ""
                    const type = parts[2] || ""
                    if (type === "loopback" || !name) return
                    rows.push({ name, type, active })
                })
                // النشطة أولاً
                rows.sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0))
                panel.netList = rows.slice(0, 6)
            }
        }
    }
    Process {
        id: prayerCityProc
        command: ["sh", "-c", "grep '^city' \"$HOME/.config/zool/prayer.conf\" 2>/dev/null | head -1 | cut -d= -f2 | sed 's/^ *//'"]
        stdout: StdioCollector { onStreamFinished: panel.prayerCity = text.trim() }
    }

    function pillColor(selected) { return selected ? Theme.gold : Qt.rgba(1, 1, 1, 0.06) }
    function pillText(selected) { return selected ? Theme.night : Theme.sand }

    component ToggleSwitch: Rectangle {
        property bool on: false
        signal toggled()
        width: 46; height: 26; radius: 13
        color: on ? Theme.gold : Qt.rgba(1, 1, 1, 0.12)
        Rectangle {
            width: 20; height: 20; radius: 10; color: Theme.night
            anchors.verticalCenter: parent.verticalCenter
            x: on ? parent.width - width - 3 : 3
            Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; onClicked: parent.toggled() }
    }

    component CardBox: Rectangle {
        default property alias content: inner.data
        property string title: ""
        radius: 16
        color: Qt.rgba(1, 1, 1, 0.04)
        border.width: 1
        border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.14)
        ColumnLayout {
            id: inner
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12
            layoutDirection: Qt.RightToLeft
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 1040; height: 660
        radius: 22
        color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.96)
        border.width: 1
        border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.35)

        MouseArea { anchors.fill: parent; onClicked: {} }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 0
            layoutDirection: Qt.RightToLeft
            spacing: 0

            // ── الشريط الجانبي (يمين) ──
            Rectangle {
                Layout.preferredWidth: 230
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

                // صفحة ٠: الرئيسية — شبكة البطاقات (مظهر · شبكة · لغة ولوحة مفاتيح)
                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    visible: panel.page === 0
                    columns: 2
                    rowSpacing: 16
                    columnSpacing: 16
                    layoutDirection: Qt.RightToLeft

                    // ١. المظهر والسمات
                    CardBox {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Text { text: "١. المظهر والسمات"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 16 }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            layoutDirection: Qt.RightToLeft
                            Repeater {
                                model: panel.themeList
                                delegate: Rectangle {
                                    readonly property bool sel: modelData === panel.currentTheme
                                    height: 34
                                    radius: 17
                                    color: panel.pillColor(sel)
                                    width: lbl.implicitWidth + 24
                                    Text { id: lbl; anchors.centerIn: parent; text: panel.themeLabels[modelData] || modelData; color: panel.pillText(sel); font.pixelSize: 13; font.family: Theme.fontUI }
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
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 6
                            layoutDirection: Qt.RightToLeft
                            Text { text: "ضبابية النوافذ (Hyprland Blur)"; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI; Layout.fillWidth: true }
                            ToggleSwitch {
                                on: panel.effectsMode === "full"
                                onToggled: {
                                    panel.effectsMode = panel.effectsMode === "full" ? "light" : "full"
                                    Quickshell.execDetached(["zool-effects", panel.effectsMode])
                                }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    // ٢. الشبكة والاتصال
                    CardBox {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        RowLayout {
                            Layout.fillWidth: true
                            layoutDirection: Qt.RightToLeft
                            Text { text: "٢. الشبكة والاتصال"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 16; Layout.fillWidth: true }
                            Rectangle {
                                height: 24; radius: 12
                                color: panel.netStatusLine === "متصل بالإنترنت" ? Qt.rgba(0.3, 0.8, 0.5, 0.18) : Qt.rgba(0.8, 0.4, 0.3, 0.18)
                                width: netLbl.implicitWidth + 18
                                Text { id: netLbl; anchors.centerIn: parent; text: panel.netStatusLine || "…"; color: panel.netStatusLine === "متصل بالإنترنت" ? Theme.acacia : Theme.terracotta; font.pixelSize: 11 }
                            }
                        }
                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: panel.netList
                            spacing: 6
                            delegate: Rectangle {
                                width: ListView.view.width
                                height: 42
                                radius: 10
                                color: Qt.rgba(1, 1, 1, 0.04)
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    layoutDirection: Qt.RightToLeft
                                    Text { text: modelData.name; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Text { text: modelData.active ? "نشط" : (modelData.type === "vpn" || modelData.type === "wireguard" ? "محفوظة" : ""); color: modelData.active ? Theme.acacia : Theme.sandDim; font.pixelSize: 11 }
                                }
                            }
                        }
                        Rectangle {
                            Layout.preferredWidth: 180; Layout.preferredHeight: 34; radius: 10; color: Qt.rgba(1,1,1,0.07)
                            Text { anchors.centerIn: parent; text: "محرّر الاتصالات"; color: Theme.sand; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
                        }
                    }

                    // تخطيطات لوحة المفاتيح
                    CardBox {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Text { text: "تخطيطات لوحة المفاتيح"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 16 }
                        RowLayout {
                            Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                            Text { text: "١."; color: Theme.sandDim; font.pixelSize: 13 }
                            Text { text: "العربية (السودان — قياسي)"; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI; Layout.fillWidth: true }
                            Rectangle { width: 36; height: 22; radius: 6; color: Qt.rgba(1,1,1,0.08); Text { anchors.centerIn: parent; text: "ara"; color: Theme.sandDim; font.pixelSize: 10 } }
                        }
                        RowLayout {
                            Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                            Text { text: "٢."; color: Theme.sandDim; font.pixelSize: 13 }
                            Text { text: "الإنجليزية (الولايات المتحدة)"; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI; Layout.fillWidth: true }
                            Rectangle { width: 36; height: 22; radius: 6; color: Qt.rgba(1,1,1,0.08); Text { anchors.centerIn: parent; text: "us"; color: Theme.sandDim; font.pixelSize: 10 } }
                        }
                        Text { text: "ALT + SHIFT للتبديل بينهما"; color: Theme.sandDim; font.pixelSize: 11 }
                        Item { Layout.fillHeight: true }
                    }

                    // ٣. اللغة والإقليم
                    CardBox {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Text { text: "٣. اللغة والإقليم"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 16 }
                        RowLayout {
                            Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { text: "لغة النظام الأساسية"; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI }
                                Text { text: panel.currentLang === "en" ? "English — LTR" : "العربية (السودان) — RTL"; color: Theme.sandDim; font.pixelSize: 11 }
                            }
                            Rectangle {
                                height: 24; radius: 12; color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.18)
                                width: defLbl.implicitWidth + 16
                                Text { id: defLbl; anchors.centerIn: parent; text: "افتراضية"; color: Theme.gold; font.pixelSize: 10 }
                            }
                            Rectangle {
                                Layout.preferredWidth: 70; Layout.preferredHeight: 28; radius: 10; color: Qt.rgba(1,1,1,0.07)
                                Text { anchors.centerIn: parent; text: "تبديل"; color: Theme.sand; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["zool-language", panel.currentLang === "en" ? "ar" : "en"]) }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { text: "الأرقام والتقويم"; color: Theme.sand; font.pixelSize: 13; font.family: Theme.fontUI }
                                Text { text: "أرقام عربية شرقية + هجري وميلادي"; color: Theme.sandDim; font.pixelSize: 11 }
                            }
                            ToggleSwitch {
                                on: Prefs.arabicNumerals && Prefs.hijri
                                onToggled: Prefs.save(!on, !on)
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                // صفحة ١: الشبكة (تفصيلية)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 1
                    Text { text: "الشبكة"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Text { text: "استخدم لوحة الإعدادات السريعة (السوبر+S) لعرض شبكات الواي فاي المتاحة والاتصال بها."; color: Theme.sandDim; font.pixelSize: 13; wrapMode: Text.WordWrap }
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
                    RowLayout {
                        Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                        Text { text: "تشغيل البلوتوث"; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.fillWidth: true }
                        ToggleSwitch {
                            on: panel.btOn
                            onToggled: { panel.btOn = !panel.btOn; Quickshell.execDetached(["bluetoothctl", "power", panel.btOn ? "on" : "off"]) }
                        }
                    }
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
                        Layout.fillWidth: true; layoutDirection: Qt.RightToLeft
                        Text { text: "الإضاءة الليلية"; color: Theme.sand; font.pixelSize: 14; font.family: Theme.fontUI; Layout.fillWidth: true }
                        ToggleSwitch {
                            on: panel.nightlightOn
                            onToggled: { panel.nightlightOn = !panel.nightlightOn; Quickshell.execDetached(["zool-nightlight", panel.nightlightOn ? "on" : "off"]) }
                        }
                    }
                }

                // صفحة ٥: اللغة ولوحة المفاتيح
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16
                    visible: panel.page === 5
                    layoutDirection: Qt.RightToLeft
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "تبديل عربي ↔ إنجليزي"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["zool-language"]) }
                    }
                }

                // صفحة ٦: مواقيت الصلاة
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14
                    visible: panel.page === 6
                    Text { text: "مواقيت الصلاة"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 20 }
                    Text { text: panel.prayerCity ? ("المدينة الحالية: " + panel.prayerCity) : "لم تُحدَّد مدينة بعد"; color: Theme.sandDim; font.pixelSize: 13 }
                    Rectangle {
                        Layout.preferredWidth: 220; Layout.preferredHeight: 40; radius: 12; color: Theme.gold
                        Text { anchors.centerIn: parent; text: "اختيار المدينة"; color: Theme.night; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["zool-prayer", "city"]); prayerCityProc.running = true } }
                    }
                }

                // صفحة ٧: حول النظام
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 10
                    visible: panel.page === 7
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
