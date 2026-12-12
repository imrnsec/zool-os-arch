#!/bin/bash
# يولّد ~/.config/zool/theme/quickshell.json للمستخدمين الحاليين
# (الملف تضيفه zool-theme من هذا التحديث فصاعداً عند كل تبديل ثيم،
#  لكن من لم يبدّل ثيمه بعد التحديث لن يملكه إلا بتشغيل هذا مرة)
set -uo pipefail
log() { echo "  [quickshell-theme] $*"; }

MAIN_USER=$(getent passwd 1000 | cut -d: -f1)
[ -z "$MAIN_USER" ] && { log "لا يوجد مستخدم UID 1000 — تخطي"; exit 0; }
UHOME=$(getent passwd 1000 | cut -d: -f6)

CURRENT=$(sudo -u "$MAIN_USER" cat "$UHOME/.config/zool/theme/name" 2>/dev/null || echo turath)
sudo -u "$MAIN_USER" env HOME="$UHOME" zool-theme set "$CURRENT" >/dev/null 2>&1 \
    && log "✓ تولّد quickshell.json للثيم: $CURRENT" \
    || log "تعذّر إعادة تطبيق الثيم (ليس حرجاً)"
