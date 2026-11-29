#!/bin/bash
# إيقاف greetd وتفعيل الإقلاع السريع المباشر إلى Hyprland عبر getty autologin
# (greetd + cage غير لازمَين في وضع الإقلاع السريع)
set -euo pipefail

log() { echo "  [disable-greetd] $*"; }

# ─── تحديد المستخدم الرئيسي (UID 1000) ──────────────────────────────────────
MAIN_USER=$(getent passwd 1000 | cut -d: -f1)
if [ -z "$MAIN_USER" ]; then
    log "لم يُعثر على مستخدم بـ UID 1000 — تخطي"
    exit 0
fi
log "المستخدم: $MAIN_USER"

# ─── إيقاف greetd وإلغاء تفعيله ─────────────────────────────────────────────
systemctl stop  greetd.service 2>/dev/null || true
systemctl disable greetd.service 2>/dev/null || true
log "✓ greetd موقوف ومعطَّل"

# ─── تفعيل getty autologin ───────────────────────────────────────────────────
/usr/local/bin/zool-login-setup auto "$MAIN_USER"
log "✓ getty autologin مُفعَّل للمستخدم $MAIN_USER"

log "✓ الإقلاع القادم: Hyprland مباشرة بلا greetd"
