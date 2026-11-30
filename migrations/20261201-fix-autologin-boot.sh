#!/bin/bash
# إصلاح شامل للإقلاع: autologin + .zprofile + إيقاف greetd
# يُعيد الكتابة حتى لو نُفِّذت الترحيلات السابقة ولم تنجح
set -uo pipefail

log() { echo "  [fix-autologin] $*"; }

# ─── المستخدم الرئيسي (UID 1000) ─────────────────────────────────────────────
MAIN_USER=$(getent passwd 1000 | cut -d: -f1)
if [ -z "$MAIN_USER" ]; then
    log "لم يُعثر على مستخدم UID 1000 — تخطي"
    exit 0
fi
UHOME=$(getent passwd 1000 | cut -d: -f6)
log "المستخدم: $MAIN_USER — المجلد: $UHOME"

# ─── إيقاف greetd نهائياً ────────────────────────────────────────────────────
systemctl stop    greetd.service 2>/dev/null || true
systemctl disable greetd.service 2>/dev/null || true
log "✓ greetd موقوف"

# ─── رفع الإخفاء عن getty@tty1 ──────────────────────────────────────────────
systemctl unmask  getty@tty1.service 2>/dev/null || true
systemctl unmask  getty@tty1 2>/dev/null || true
# احذف الوحدة المُخفاة يدوياً إن بقيت
rm -f /etc/systemd/system/getty@tty1.service  2>/dev/null || true
log "✓ getty@tty1 مرفوع الإخفاء"

# ─── تفعيل getty@tty1 ────────────────────────────────────────────────────────
systemctl enable  getty@tty1.service 2>/dev/null || true
log "✓ getty@tty1 مُفعَّل"

# ─── كتابة autologin.conf بـ Python (لا مشاكل glob في zsh) ──────────────────
DROPIN=/etc/systemd/system/getty@tty1.service.d/autologin.conf
mkdir -p "$(dirname "$DROPIN")"
python3 - "$MAIN_USER" "$DROPIN" << 'PYEOF'
import sys
user, path = sys.argv[1], sys.argv[2]
content = (
    "[Service]\n"
    "ExecStart=\n"
    "ExecStart=-/sbin/agetty --noclear --autologin " + user + " %I $TERM\n"
)
open(path, "w").write(content)
print("  autologin.conf:", path)
PYEOF
log "✓ autologin.conf مكتوب"

# ─── كتابة .zprofile بـ Python ───────────────────────────────────────────────
ZPROFILE="$UHOME/.zprofile"
python3 - "$ZPROFILE" << 'PYEOF'
import sys, os
path = sys.argv[1]
content = """\
# ~/.zprofile — إقلاع سريع: Hyprland مباشرةً من tty1
if [ "$(tty)" = "/dev/tty1" ] && [ -z "${WAYLAND_DISPLAY}" ] && [ -z "${DISPLAY}" ]; then
    export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=Hyprland
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    export SDL_VIDEODRIVER=wayland QT_QPA_PLATFORM=wayland
    if command -v start-hyprland >/dev/null 2>&1; then exec start-hyprland
    else exec Hyprland; fi
fi
"""
open(path, "w").write(content)
print("  .zprofile:", path)
PYEOF
# المالك: المستخدم الرئيسي
chown "$MAIN_USER:$MAIN_USER" "$ZPROFILE" 2>/dev/null || true
chmod 644 "$ZPROFILE"
log "✓ .zprofile مكتوب"

# ─── إعادة تحميل systemd ─────────────────────────────────────────────────────
systemctl daemon-reload
log "✓ daemon-reload"

log "✓ الإقلاع القادم: $MAIN_USER → tty1 autologin → Hyprland مباشرة"
