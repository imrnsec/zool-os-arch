#!/bin/bash
# التحوّل الإلزامي إلى Quickshell: لا مزيد من wofi/waybar-مُشغَّل-تلقائياً/mako.
#   - يوقف أي wofi/mako/waybar قديمة لا تزال تعمل من الجلسة السابقة
#   - يحذف ملف العلم القديم quickshell-enabled (لم يعد له معنى، الشريط إلزامي الآن)
#   - يثبّت quickshell-git عبر yay إن لم يكن مثبّتاً (AUR فقط، غير موجود في مستودعات آرتش الرسمية)
#   - يعيد تشغيل qs -c zool على الجلسات الحالية
set -uo pipefail
log() { echo "  [mandatory-quickshell] $*"; }

MAIN_USER=$(getent passwd 1000 | cut -d: -f1)
[ -z "$MAIN_USER" ] && { log "لا يوجد مستخدم UID 1000 — تخطي"; exit 0; }
UHOME=$(getent passwd 1000 | cut -d: -f6)

# تثبيت quickshell-git إن لزم (AUR فقط)
if ! command -v qs >/dev/null 2>&1; then
    log "Quickshell غير مثبَّت — يحاول تثبيته عبر yay (AUR)…"
    if ! command -v yay >/dev/null 2>&1; then
        sudo -u "$MAIN_USER" bash -c '
            set -e
            tmp=$(mktemp -d)
            git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" 2>/dev/null
            cd "$tmp/yay-bin" && makepkg -si --noconfirm 2>/dev/null
            rm -rf "$tmp"
        ' && log "✓ تم تثبيت yay" || log "تعذّر تثبيت yay تلقائياً — ثبّت quickshell-git يدوياً: yay -S quickshell-git"
    fi
    if command -v yay >/dev/null 2>&1; then
        sudo -u "$MAIN_USER" yay -S --noconfirm quickshell-git >/dev/null 2>&1 \
            && log "✓ تم تثبيت quickshell-git" \
            || log "تعذّر تثبيت quickshell-git تلقائياً — ثبّته يدوياً: yay -S quickshell-git"
    fi
fi

# تنظيف العلم القديم
rm -f "$UHOME/.config/zool/quickshell-enabled" 2>/dev/null

# إيقاف الطبقة القديمة إن كانت تعمل من قبل التحديث، وتشغيل Quickshell
if [ -n "${WAYLAND_DISPLAY:-}" ] || pgrep -u "$MAIN_USER" -x Hyprland >/dev/null 2>&1; then
    sudo -u "$MAIN_USER" pkill -x wofi 2>/dev/null
    sudo -u "$MAIN_USER" pkill -x mako 2>/dev/null
    sudo -u "$MAIN_USER" pkill -x waybar 2>/dev/null
    if command -v qs >/dev/null 2>&1; then
        sudo -u "$MAIN_USER" zool-quickshell-restart >/dev/null 2>&1 &
        log "✓ أُعيد تشغيل Quickshell"
    fi
else
    log "لا توجد جلسة Hyprland حالية — سيُشغَّل Quickshell تلقائياً عند تسجيل الدخول القادم"
fi
