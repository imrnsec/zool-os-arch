// زول OS — نقطة دخول Quickshell
// يُشغَّل بـ: qs -c zool   (بدل waybar — انظر hyprland.lua)
import QtQuick
import Quickshell
import "./components"

ShellRoot {
    Bar {}
    QuickSettings {}
    Launcher {}
    PowerMenu {}
    Workspaces {}
    Popups {}
    Tools {}
    Notifications {}
    Settings {}
    Menu {}
    Picker {}
}
