#!/bin/bash
# إصلاح: systemd-networkd-wait-online يُفشل الإقلاع لأن زول يستخدم NetworkManager
# (وليس systemd-networkd) — الخدمة تنتظر شيئاً غير موجود فتنتهي مهلتها وتُسبّب
# cycling لـ systemd-resolved وتُؤخّر الإقلاع بعدة ثوانٍ
set -euo pipefail

log() { echo "  [network-fix] $*"; }

# ─── إخفاء الخدمة عديمة الفائدة ─────────────────────────────────────────────
# NetworkManager-wait-online هي الصحيحة لزول — networkd-wait-online غير لازمة
if systemctl is-enabled systemd-networkd-wait-online.service 2>/dev/null | grep -qv masked; then
    systemctl mask systemd-networkd-wait-online.service 2>/dev/null || true
    log "✓ أُخفيت systemd-networkd-wait-online (سبب التأخير والـ cycling)"
fi

# ─── التأكد أن NetworkManager-wait-online مُفعَّلة بدلاً منها ───────────────
if systemctl list-unit-files NetworkManager-wait-online.service 2>/dev/null | grep -q NetworkManager; then
    systemctl enable NetworkManager-wait-online.service 2>/dev/null || true
    log "✓ NetworkManager-wait-online مُفعَّلة"
fi

# ─── تقليص مهلة انتظار الشبكة (اختياري — تُسرّع الإقلاع إن لا إنترنت) ──────
mkdir -p /etc/systemd/system/NetworkManager-wait-online.service.d
cat > /etc/systemd/system/NetworkManager-wait-online.service.d/timeout.conf << 'EOF'
[Service]
# انتظر 15 ثانية بحد أقصى بدلاً من الافتراضي (120 ثانية) — يمنع التأخير الطويل بلا شبكة
TimeoutStartSec=15
EOF
log "✓ مهلة انتظار الشبكة: 15 ثانية"

log "✓ مشكلة Network Name Resolution cycling محلولة — تأثر مباشر بهذا الإصلاح"
