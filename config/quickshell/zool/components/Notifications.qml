// زول OS — خادم الإشعارات (Quickshell، المرحلة ٥)
// يحلّ محل mako فقط عند تفعيل Quickshell (hyprland.lua لا يشغّل mako حينها)
// بدل تشغيل خادمي إشعارات معاً على نفس اسم DBus. راجع ملاحظة الأمان أدناه.
// غير مُختبَر على عتاد فعلي — واجهة Quickshell.Services.Notifications مكتوبة
// باجتهاد وفق التوثيق المعروف، وقد تحتاج تصحيح أسماء خصائص بسيطة عند أول تشغيل حقيقي.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import "../"

Item {
    id: root

    property bool dndOn: false
    property var toasts: []     // إشعارات منبثقة مؤقتة
    property var history: []    // سجل كامل لمركز الإشعارات

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true

        onNotification: (notification) => {
            notification.tracked = true
            const entry = {
                id: notification.id,
                appName: notification.appName || "",
                summary: notification.summary || "",
                body: notification.body || "",
                urgency: notification.urgency !== undefined ? notification.urgency : 1,
                time: Qt.formatTime(new Date(), "hh:mm")
            }
            root.history = [entry].concat(root.history).slice(0, 50)
            if (!root.dndOn) {
                root.toasts = root.toasts.concat([entry])
                const dur = (notification.appName === "zool-osd") ? 1200 : 6000
                toastTimer.schedule(entry.id, dur)
            }
        }
    }

    Timer {
        id: toastTimer
        interval: 300
        running: false
        repeat: false
        property var queue: ({})
        function schedule(id, dur) {
            queue[id] = Date.now() + dur
            if (!running) { interval = 300; restart() }
        }
        onTriggered: {
            const now = Date.now()
            let changed = false
            for (const k of Object.keys(queue)) {
                if (now >= queue[k]) {
                    root.toasts = root.toasts.filter(t => String(t.id) !== String(k))
                    delete queue[k]
                    changed = true
                }
            }
            if (Object.keys(queue).length > 0) restart()
        }
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { center.visible = !center.visible }
        function show(): void { center.visible = true }
        function hide(): void { center.visible = false }
        function toggleDnd(): void { root.dndOn = !root.dndOn }
        function dismissAll(): void { root.toasts = [] }
    }

    // ── الإشعارات المنبثقة (أعلى يسار، تحت الشريط) ──
    PanelWindow {
        anchors { top: true; left: true }
        margins { top: 70; left: 16 }
        implicitWidth: 360
        implicitHeight: toastCol.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zool-toasts"
        exclusiveZone: 0
        mask: Region { item: toastCol }

        ColumnLayout {
            id: toastCol
            width: parent.width
            spacing: 10
            Repeater {
                model: root.toasts
                delegate: Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: tc.implicitHeight + 24
                    radius: 18
                    color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.92)
                    border.width: 1
                    border.color: modelData.urgency >= 2 ? Theme.terracotta : Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.4)
                    ColumnLayout {
                        id: tc
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4
                        RowLayout {
                            layoutDirection: Qt.RightToLeft
                            Text { text: modelData.summary; color: Theme.sand; font.pixelSize: 14; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: modelData.time; color: Theme.sandDim; font.pixelSize: 11 }
                        }
                        Text {
                            visible: modelData.body.length > 0
                            text: modelData.body
                            color: Theme.sandDim
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.toasts = root.toasts.filter(t => t.id !== modelData.id) }
                }
            }
        }
    }

    // ── مركز الإشعارات ──
    PanelWindow {
        id: center
        visible: false
        anchors { top: true; right: true }
        margins { top: 68; right: 24 }
        implicitWidth: 400
        implicitHeight: 480
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zool-notification-center"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        HyprlandFocusGrab { windows: [center]; active: center.visible; onCleared: center.visible = false }

        Rectangle {
            anchors.fill: parent
            radius: 26
            color: Qt.rgba(Theme.night.r, Theme.night.g, Theme.night.b, 0.92)
            border.width: 1
            border.color: Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.35)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: Qt.RightToLeft
                    Icon { glyph: Icons.bellSimple; color: Theme.sand; size: 18 }
                    Text { text: "الإشعارات"; color: Theme.sand; font.family: Theme.fontHead; font.bold: true; font.pixelSize: 17 }
                    Item { Layout.fillWidth: true }
                    Text { text: "مسح الكل"; color: Theme.sandDim; font.pixelSize: 12
                        MouseArea { anchors.fill: parent; onClicked: root.history = [] } }
                }

                RowLayout {
                    Layout.fillWidth: true
                    layoutDirection: Qt.RightToLeft
                    Text { text: "عدم الإزعاج"; color: Theme.sand; font.pixelSize: 14; Layout.fillWidth: true }
                    Rectangle {
                        width: 46; height: 26; radius: 13
                        color: root.dndOn ? Theme.gold : Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            width: 20; height: 20; radius: 10
                            y: 3
                            x: root.dndOn ? 3 : parent.width - width - 3
                            color: Theme.night
                            Behavior on x { NumberAnimation { duration: 120 } }
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.dndOn = !root.dndOn }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: root.history
                    delegate: Rectangle {
                        width: ListView.view.width
                        implicitHeight: hc.implicitHeight + 20
                        radius: 14
                        color: Qt.rgba(1, 1, 1, 0.05)
                        ColumnLayout {
                            id: hc
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 3
                            RowLayout {
                                layoutDirection: Qt.RightToLeft
                                Text { text: modelData.summary; color: Theme.sand; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: modelData.time; color: Theme.sandDim; font.pixelSize: 10 }
                            }
                            Text {
                                visible: modelData.body.length > 0
                                text: modelData.body
                                color: Theme.sandDim
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
