// زول OS — ألوان الثيم الحالي لـ Quickshell
// يكتب هذا الملفَ (قيمَ الخصائص أدناه عبر JSON خارجي) أمرُ zool-theme في:
//   ~/.config/zool/theme/quickshell.json
// ونقرأه هنا عبر FileView بدل تضمين القيم مباشرة، حتى يتحدّث الشكل فوراً
// عند تبديل الثيم بلا إعادة تشغيل Quickshell.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme

    // ── قيم احتياطية (ثيم رمال مروي) حتى يُقرأ ملف الثيم ──
    property color night: "#071318"
    property color surface: "#0d2026"
    property color surface2: "#1d5560"
    property color sand: "#f3e6c8"
    property color sandDim: "#d9cfb6"
    property color gold: "#e3b04b"
    property color goldLight: "#f6d890"
    property color terracotta: "#c4673d"
    property color teal: "#4fa3a5"
    property color tealLight: "#7ccbcd"
    property color acacia: "#7fd0a0"
    property color magenta: "#c58bb0"

    readonly property string fontHead: "Reem Kufi"
    readonly property string fontUI: "IBM Plex Sans Arabic"
    readonly property string fontMono: "JetBrains Mono"

    property FileView _file: FileView {
        path: Quickshell.env("HOME") + "/.config/zool/theme/quickshell.json"
        watchChanges: true
        onLoaded: theme._apply(JSON.parse(text()))
        onFileChanged: reload()
    }

    function _apply(c) {
        if (!c) return
        if (c.night) night = c.night
        if (c.surface) surface = c.surface
        if (c.surface2) surface2 = c.surface2
        if (c.sand) sand = c.sand
        if (c.sandDim) sandDim = c.sandDim
        if (c.gold) gold = c.gold
        if (c.goldLight) goldLight = c.goldLight
        if (c.terracotta) terracotta = c.terracotta
        if (c.teal) teal = c.teal
        if (c.tealLight) tealLight = c.tealLight
        if (c.acacia) acacia = c.acacia
        if (c.magenta) magenta = c.magenta
    }
}
