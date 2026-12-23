#!/bin/bash
# مزامنة قسرية لمرة واحدة لإعدادات Hyprland الحرجة.
#
# السبب: آلية zool-update القديمة كانت تقارن ملف المستخدم الحالي بنسخة
# افتراضية قديمة مخبّأة فقط؛ إن اختلّت هذه المقارنة ولو مرة واحدة (أي خلل
# سابق، تحديث مقاطَع، إلخ) يظل الملف "محفوظاً كمعدَّل يدوياً" إلى الأبد —
# حتى لو المستخدم لم يُعدِّله فعلياً — فلا تصل التحديثات الحرجة (مثل جعل
# Quickshell إلزامياً بدل Waybar/Wofi/Mako) أبداً، رغم تكرار "zool-update"
# دون أي رسالة خطأ. هذه الترحيلة تُصلح الموجودين عالقين على هذا الوضع.
#
# الإجراء: تأخذ نسخة احتياطية من أي ملف مختلف فعلياً ثم تُزامنه بالقوة مع
# النسخة الافتراضية الجديدة. بعد هذه الترحيلة تتولى آلية "الدفتر" الجديدة
# في zool-update المقارنة الموثوقة فلا تتكرر المشكلة.
set -uo pipefail
log() { echo "  [force-resync-hypr] $*"; }

MAIN_USER=$(getent passwd 1000 | cut -d: -f1)
[ -z "$MAIN_USER" ] && { log "لا يوجد مستخدم UID 1000 — تخطي"; exit 0; }
UHOME=$(getent passwd 1000 | cut -d: -f6)
SKEL=/etc/skel/.config
STAMP=$(date +%Y%m%d%H%M%S)
BACKUP="$UHOME/.config-backup-$STAMP"
changed=0

for rel in hypr/hyprland.lua hypr/hypridle.conf; do
    live="$UHOME/.config/$rel"
    fresh="$SKEL/$rel"
    [ -f "$fresh" ] || continue
    if [ -f "$live" ] && ! cmp -s "$live" "$fresh"; then
        mkdir -p "$BACKUP/$(dirname "$rel")"
        cp -a "$live" "$BACKUP/$rel"
        changed=1
    fi
    install -D -m 644 -o "$MAIN_USER" -g "$MAIN_USER" "$fresh" "$live"
done

if [ "$changed" = 1 ]; then
    chown -R "$MAIN_USER:$MAIN_USER" "$BACKUP" 2>/dev/null
    log "تمت المزامنة القسرية؛ نسخة من الملفات القديمة محفوظة في: $BACKUP"
else
    log "لا شيء كان مختلفاً — لا حاجة لنسخة احتياطية"
fi

# إعادة تحميل Hyprland إن كانت الجلسة قائمة
if pgrep -u "$MAIN_USER" -x Hyprland >/dev/null 2>&1; then
    sudo -u "$MAIN_USER" hyprctl reload >/dev/null 2>&1 || true
    log "أُعيد تحميل إعدادات Hyprland"
fi
