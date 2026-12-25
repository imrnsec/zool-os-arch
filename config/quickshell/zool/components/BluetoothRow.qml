// زول OS — صف جهاز بلوتوث واحد داخل لوحة الإعدادات السريعة
import QtQuick
import QtQuick.Layouts
import "../"

Rectangle {
    id: row
    property string mac: ""
    property string name: ""
    property bool paired: false
    property bool connected: false
    property bool busy: false
    signal actionRequested()   // اتصال إن لم يكن متصلاً، أو فصل إن كان متصلاً

    implicitHeight: 48
    radius: 14
    color: connected ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.14) : Qt.rgba(1, 1, 1, 0.05)
    border.width: connected ? 1 : 0
    border.color: Theme.gold

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        layoutDirection: Qt.RightToLeft
        spacing: 10

        Icon { glyph: Icons.bluetooth; color: row.connected ? Theme.gold : Theme.sand; size: 16 }
        Text {
            text: row.name || row.mac
            color: Theme.sand
            font.pixelSize: 13
            font.family: Theme.fontUI
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
        Text {
            visible: row.busy
            text: "جارٍ…"
            color: Theme.goldLight
            font.pixelSize: 11
        }
        Text {
            visible: !row.busy
            text: row.connected ? "متصل" : (row.paired ? "مقترن" : "")
            color: row.connected ? Theme.acacia : Theme.sandDim
            font.pixelSize: 11
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: if (!row.busy) row.actionRequested()
    }
}
