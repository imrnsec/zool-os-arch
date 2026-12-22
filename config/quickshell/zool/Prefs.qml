// زول OS — تفضيلات العرض (اللغة، الأرقام، التقويم) لـ Quickshell
// يكتب هذا الملفَ تطبيقُ الإعدادات (Settings.qml) في:
//   ~/.config/zool/display-prefs.json
// ونقرأه هنا عبر FileView حتى يتحدّث الشكل فوراً في كل اللوحات دون إعادة تشغيل.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: prefs

    // ── افتراضي: أرقام عربية شرقية + تاريخ هجري ──
    property bool arabicNumerals: true
    property bool hijri: true

    property FileView _file: FileView {
        path: Quickshell.env("HOME") + "/.config/zool/display-prefs.json"
        watchChanges: true
        onLoaded: prefs._apply(JSON.parse(text()))
        onFileChanged: reload()
        onLoadFailed: (error) => {} // الملف قد لا يكون موجوداً بعد — تُستخدم القيم الافتراضية
    }

    function _apply(p) {
        if (!p) return
        if (p.arabicNumerals !== undefined) arabicNumerals = !!p.arabicNumerals
        if (p.hijri !== undefined) hijri = !!p.hijri
    }

    function save(newArabicNumerals, newHijri) {
        arabicNumerals = newArabicNumerals
        hijri = newHijri
        const json = JSON.stringify({ arabicNumerals: newArabicNumerals, hijri: newHijri })
        Quickshell.execDetached(["sh", "-c",
            "mkdir -p \"$HOME/.config/zool\" && printf '%s' " + JSON.stringify(json) + " > \"$HOME/.config/zool/display-prefs.json\""])
    }
}
