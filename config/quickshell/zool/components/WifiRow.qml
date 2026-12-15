// زول OS — صف شبكة واي فاي واحد داخل لوحة الإعدادات السريعة
import QtQuick
import QtQuick.Layouts
import "../"

Rectangle {
    id: row
    property string ssid: ""
    property int signalStrength: 0
    property bool secured: false
    property bool inUse: false
    property bool connecting: false
    signal connectRequested(string password)

    property bool askingPassword: false
    property string passwordDraft: ""

    implicitHeight: header.height + (askingPassword ? passwordBox.height + 8 : 0) + 16
    radius: 14
    color: inUse ? Qt.rgba(Theme.gold.r, Theme.gold.g, Theme.gold.b, 0.14) : Qt.rgba(1, 1, 1, 0.05)
    border.width: inUse ? 1 : 0
    border.color: Theme.gold

    RowLayout {
        id: header
        x: 8; y: 8
        width: parent.width - 16
        layoutDirection: Qt.RightToLeft
        spacing: 10

        Icon { glyph: Icons.wifi; color: row.inUse ? Theme.gold : Theme.sand; size: 17 }
        Text {
            text: row.ssid
            color: Theme.sand
            font.pixelSize: 14
            font.family: Theme.fontUI
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
        Icon { visible: row.secured; glyph: Icons.lock; color: Theme.sandDim; size: 13 }
        Text { text: row.signalStrength + "%"; color: Theme.sandDim; font.pixelSize: 11 }
        Text {
            visible: row.connecting
            text: "يتصل…"
            color: Theme.goldLight
            font.pixelSize: 12
        }
    }

    MouseArea {
        x: 0; y: 0
        width: parent.width; height: header.height + 16
        onClicked: {
            if (row.connecting || row.inUse) return
            if (row.secured) row.askingPassword = !row.askingPassword
            else row.connectRequested("")
        }
    }

    RowLayout {
        id: passwordBox
        visible: row.askingPassword
        x: 8
        y: header.y + header.height + 8
        width: parent.width - 16
        layoutDirection: Qt.RightToLeft
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            radius: 10
            color: Qt.rgba(1, 1, 1, 0.08)
            border.width: 1
            border.color: Qt.rgba(Theme.sandDim.r, Theme.sandDim.g, Theme.sandDim.b, 0.25)
            TextInput {
                anchors.fill: parent
                anchors.margins: 8
                color: Theme.sand
                font.pixelSize: 13
                echoMode: TextInput.Password
                horizontalAlignment: TextInput.AlignRight
                text: row.passwordDraft
                onTextChanged: row.passwordDraft = text
                Keys.onReturnPressed: { row.connectRequested(row.passwordDraft); row.askingPassword = false }
            }
        }
        Rectangle {
            Layout.preferredWidth: 60
            Layout.preferredHeight: 34
            radius: 10
            color: Theme.gold
            Text { anchors.centerIn: parent; text: "اتصال"; color: Theme.night; font.pixelSize: 12 }
            MouseArea {
                anchors.fill: parent
                onClicked: { row.connectRequested(row.passwordDraft); row.askingPassword = false }
            }
        }
    }
}
