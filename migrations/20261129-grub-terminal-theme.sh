#!/bin/bash
# ترحيل: تحديث ثيم GRUB إلى تصميم Terminal الجديد
# يستبدل الثيم القديم (skyscape + أهرامات) بالتصميم الجديد (CLI/terminal)
set -euo pipefail

THEME_DEST="/boot/grub/themes/zool"
FONTS="/usr/share/fonts/zool"
SRC_ASSETS="/usr/share/zool/grub-theme"

log() { echo "  [grub-theme] $*"; }

# ─── جلب الأصول المُحدَّثة ──────────────────────────────────────────────────
# الأصول محفوظة في /usr/share/zool/grub-theme (تأتي مع zool-update من share/)
if [ ! -d "$SRC_ASSETS" ]; then
    log "الأصول غير موجودة في $SRC_ASSETS — تخطي"
    exit 0
fi

# ─── نسخ ملفات الثيم ────────────────────────────────────────────────────────
log "نسخ theme.txt والصور..."
mkdir -p "$THEME_DEST"
cp -f "$SRC_ASSETS/theme.txt"    "$THEME_DEST/"
cp -f "$SRC_ASSETS/background.png" "$THEME_DEST/"
cp -f "$SRC_ASSETS/select_w.png"   "$THEME_DEST/"
cp -f "$SRC_ASSETS/select_c.png"   "$THEME_DEST/"
cp -f "$SRC_ASSETS/select_e.png"   "$THEME_DEST/"

# ─── توليد الخطوط PF2 ───────────────────────────────────────────────────────
if command -v grub-mkfont >/dev/null 2>&1 && [ -d "$FONTS" ]; then
    log "توليد خطوط GRUB..."
    grub-mkfont -s 32 -o "$THEME_DEST/reemkufi_bold_32.pf2"   "$FONTS/ReemKufi-Bold.ttf"       2>/dev/null || true
    grub-mkfont -s 30 -o "$THEME_DEST/amiri_bold_30.pf2"      "$FONTS/Amiri-Latin-Bold.ttf"    2>/dev/null || true
    grub-mkfont -s 20 -o "$THEME_DEST/amiri_bold_20.pf2"      "$FONTS/Amiri-Latin-Bold.ttf"    2>/dev/null || true
    grub-mkfont -s 20 -o "$THEME_DEST/amiri_regular_20.pf2"   "$FONTS/Amiri-Latin-Regular.ttf" 2>/dev/null || true
    grub-mkfont -s 14 -o "$THEME_DEST/amiri_regular_14.pf2"   "$FONTS/Amiri-Latin-Regular.ttf" 2>/dev/null || true
else
    log "⚠ grub-mkfont غير موجود أو الخطوط مفقودة — ستظهر القائمة بالخط الافتراضي"
fi

# ─── تحديث grub.cfg ────────────────────────────────────────────────────────
if command -v grub-mkconfig >/dev/null 2>&1; then
    log "تحديث grub.cfg..."
    grub-mkconfig -o /boot/grub/grub.cfg 2>/dev/null
fi

log "✓ ثيم GRUB Terminal مُطبَّق — سيظهر في الإقلاع القادم"
