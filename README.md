# Zool OS — زول

توزيعة لينكس سودانية خفيفة، مبنية على Arch Linux بسطح مكتب Hyprland.

[![Download](https://img.shields.io/badge/تحميل-ISO-e8b04a)](https://github.com/imrnsec/zool-os-arch/releases/latest)
![Arch](https://img.shields.io/badge/Arch-Linux-1793d1?logo=archlinux&logoColor=white)
![Size](https://img.shields.io/badge/الحجم-1.9GB-d46a43)

## لماذا «زول»؟

كلمة «زول» بالسودانية تعني «الشخص»، وهي أشهر كلمة تميّز السودانيين في أي مكان. سُمّي النظام بها ليُعرَف فوراً كنظام سوداني.

الهوية البصرية مستوحاة من أهرامات مروي وشمس السودان والتقاء النيلين (الأزرق والأبيض) عند المقرن.

## المميزات

- **خفيف:** ملف الـ ISO نحو 1.9GB فقط.
- **هوية سودانية متكاملة:** ثيم GRUB خاص، شعار متحرك عند الإقلاع، شريط علوي عائم بألوان هادئة.
- **ستة ثيمات** (`SUPER + T` أو `zool-theme set <اسم>`) تغيّر الألوان والخلفية معاً: تراث، خرطوم، رمال مروي، ليل النيل، فجر كوش، أخضر الجزيرة.
- **شريط Quickshell تجريبي** يستبدل Waybar/Wofi/Mako تدريجياً — تفصيل كامل في القسم أدناه.
- **شاشة دخول مقسومة:** صورة الثيم الحالي في جهة، لوح دخول في الجهة الأخرى، مع الوقت وأزرار الطاقة.
- **أوقات الصلاة والتاريخ الهجري** في الشريط العلوي مع إشعار الأذان، تُحسب محلياً بلا إنترنت (`zool-prayer`).
- **خطوط عربية مدمجة:** IBM Plex Sans Arabic للواجهة، Reem Kufi للعناوين، Amiri للنصوص.
- **عربي كامل من اليمين لليسار** عبر `zool-language`.
- **Zool Terminal:** طرفية خاصة فوق محرّك VTE، بدعم مختلط للعربي والإنجليزي بالاتجاه الصحيح لكل منهما.
- **مثبّت رسومي بالعربية** (`zool-install`).
- **قائمة زول الهرمية** (`SUPER + Z`) على نمط Omarchy: التطبيقات، المظهر، أدوات، الإعداد، تثبيت، تحديث.
- **تثبيت البرامج** من مستودعات Arch أو AUR (`zool-pkg-install`, `zool-pkg-aur-install`).
- **تحديث بلا إعادة تثبيت** (`zool-update`).
- **دعم اللابتوب:** تنبيه البطارية، الضوء الليلي، إيماءات لوحة اللمس.
- **مهيّأ للأجهزة الضعيفة:** ذاكرة zram وفك ترميز فيديو بالعتاد.
- **تطبيقات الويب:** إضافة أي موقع كتطبيق مستقل.
- **جدار ناري مفعّل** بعد التثبيت.
- **وسائط جاهزة:** ترميزات فيديو وصوت، قارئ PDF، عارض صور، مشغّل mpv.

## الواجهة

**الشريط العلوي (Waybar):** شريط عائم نصف شفاف بثلاثة ألوان فقط — رملي لوحدات الحالة، ذهبي للشعار ومساحة العمل النشطة ووقت الصلاة القريب، أحمر للتحذيرات الحرجة فقط.

| اليسار | الوسط | اليمين |
|---|---|---|
| الشعار، مساحات العمل، النوافذ المفتوحة | الوقت، التاريخ الهجري، وقت الصلاة | علبة النظام، اللغة، المعالج، الذاكرة، الصوت، الشبكة، البطارية، الطاقة |

**قائمة التطبيقات (Wofi):** بطاقات شبكية بثلاثة أعمدة، الأيقونة فوق الاسم، تتلوّن البطاقة المحدَّدة بلون الثيم الذهبي.

## Quickshell (تجريبي)

اتجاه بصري جديد ("النيل × كوش") يُبنى تدريجياً فوق [Quickshell](https://quickshell.outfoxxed.me) بدل Waybar/Wofi/Mako، بأيقونات [Phosphor](https://phosphoricons.com) مُضمَّنة في المستودع وألوان الثيم الحالي حيّة.

غير مُفعَّل افتراضياً، وغير مُختبَر بعد على عتاد حقيقي. التفعيل اختياري ويرجع للنظام القديم فوراً عند الحاجة.

```bash
yay -S quickshell-git     # مرة واحدة فقط
zool-quickshell-toggle    # تفعيل، أو رجوع إلى Waybar+Mako
```

أو من قائمة زول: `SUPER + Z` → المظهر → الشريط الجديد Quickshell.

المكوّنات الموجودة حالياً (كلها في `config/quickshell/zool/`):

| المكوّن | المفتاح | البديل القديم |
|---|---|---|
| الشريط العلوي | — | Waybar |
| الإعدادات السريعة | `SUPER + S` | — |
| المُشغِّل | `SUPER + Space` | Wofi |
| قائمة الطاقة | `SUPER + Esc` | `zool-power` |
| نظرة مساحات العمل | `SUPER + Tab` | — |
| التقويم والوسائط والصينية | `SUPER + D` | — |
| الحافظة والرموز | `SUPER + C` | `zool-clipboard` |
| مركز الإشعارات | `SUPER + A` | يحلّ محل Mako عند التفعيل |

شاشة القفل تبقى عبر `hyprlock`، ولقطة الشاشة عبر `grim`/`slurp`: كلاهما يعمل جيداً ولم يُعَد بناؤه.

## التنزيل

نزّل ملف الـ ISO من [Releases](https://github.com/imrnsec/zool-os-arch/releases/latest)، وتحقق من سلامته إن رغبت:

```bash
sha256sum -c zoolos-*.iso.sha256
```

## كتابة النظام على فلاشة

هذه الخطوة تمسح كل ما على الفلاشة. تأكد من اسمها قبل البدء.

من لينكس:
```bash
lsblk
sudo dd if=zoolos-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

من ويندوز: [Rufus](https://rufus.ie) بوضع DD Image، أو [balenaEtcher](https://etcher.balena.io).

## الإقلاع والتجربة

1. أعد تشغيل الجهاز واضغط مفتاح قائمة الإقلاع (عادة F12 أو F9 أو Esc).
2. اختر الفلاشة؛ إن ظهر لها بندان فاختر الذي يحمل UEFI أو EFI.
3. في GRUB اختر Zool OS (أو خيار safe graphics إن ظهرت شاشة سوداء).
4. يفتح النظام مباشرة في وضع حي دون تغيير أي شيء في الجهاز.

## التثبيت على القرص

التثبيت يمسح القرص المختار بالكامل. انسخ ملفاتك المهمة أولاً.

1. من النظام الحي: `SUPER + Z` ثم تثبيت زول.
2. اختر القرص الهدف، وأدخل اسم المستخدم واسم الجهاز وكلمة المرور والمنطقة الزمنية.
3. اختر الدخول التلقائي إن رغبت (يفيد عند مشاكل شاشة الدخول).
4. أكّد وانتظر الانتهاء، ثم أخرج الفلاشة وأعد التشغيل.

سجل التثبيت محفوظ في `/tmp/zool-install.log` على النظام الحي.

## أهم الاختصارات

| الاختصار | الوظيفة |
|---|---|
| `SUPER + F1` | عرض كل الاختصارات |
| `SUPER + Z` | قائمة زول |
| `SUPER + Return` | طرفية زول |
| `SUPER + Space` | قائمة التطبيقات |
| `SUPER + B` / `SUPER + E` | المتصفح / مدير الملفات |
| `SUPER + W` / `ALT + F4` | إغلاق النافذة |
| `SUPER + T` | تغيير الثيم |
| `SUPER + C` | سجل الحافظة |
| `SUPER + N` | الضوء الليلي |
| `SUPER + L` | قفل الشاشة |
| `SUPER + Escape` | قائمة الطاقة |
| `Alt + Shift` | تبديل اللغة |
| `SUPER + S` / `Tab` / `D` / `A` | إعدادات سريعة / مساحات العمل / التقويم / الإشعارات — Quickshell فقط |

## المتطلبات

- معالج 64-بت (x86_64).
- ذاكرة 2GB على الأقل، والأفضل 4GB.
- مساحة قرص 15GB فأكثر للتثبيت.
- يعمل بوضع UEFI و BIOS (Legacy).

## هيكل المستودع

| المجلد | يُنسخ إلى | المحتوى |
|---|---|---|
| `bin/` | `/usr/local/bin` | أوامر زول |
| `config/` | `/etc/skel/.config` | Hyprland، Waybar، Wofi، Mako، و`quickshell/zool` التجريبي |
| `etc/` | `/etc` | إعدادات النظام (الجلسة، systemd، mkinitcpio، Plymouth) |
| `share/` | `/usr/share` | الشعار والخلفيات والخطوط وثيم Plymouth |
| `themes/` | `/usr/share/zool/themes` | ثيمات زول |
| `default/` | `/usr/share/zool/default` | الافتراضيات (ملف القائمة `menu.conf`) |
| `migrations/` | — | ترحيلات تُنفَّذ مرة عند `zool-update` |
| `iso/` | — | إعدادات الـ ISO: الحزم، GRUB، Syslinux |

## التحديث

```bash
zool-update          # حزم النظام + آخر ملفات زول
zool-update --zool    # ملفات زول فقط
zool-update check    # هل يوجد تحديث؟
```

## البناء من المصدر

```bash
sudo pacman -S --needed archiso git grub squashfs-tools libisoburn mtools dosfstools freetype2
git clone -b zool-os-arch https://github.com/imrnsec/zool-os-arch
cd zool-os-arch
bash build-zoolos.sh
```

ينتج ملف `zoolos-….iso` مع مجموعه `.sha256`. يلزم 12GB مساحة حرة. التفاصيل الكاملة في [`docs/BUILD.md`](docs/BUILD.md).

## ملاحظات معروفة

- شاشة سوداء بعد التثبيت على بعض الأجهزة القديمة (Intel Atom/Celeron): اختر الدخول التلقائي أثناء التثبيت.
- Quickshell تجريبي وغير مُختبَر على عتاد حقيقي بعد؛ `zool-quickshell-toggle` يرجع للنظام القديم فوراً عند الحاجة.
- المشروع ما زال في مرحلة مبكرة. الإبلاغ عن الأخطاء مرحّب به في [Issues](https://github.com/imrnsec/zool-os-arch/issues).

## المساهمة

الأفكار والتصاميم والترجمات وإصلاحات الأخطاء كلها مرحّب بها عبر Issue أو Pull Request.

## الترخيص

بنية المستودع وأدوات الحزم مستوحاة من [Omarchy](https://github.com/basecamp/omarchy) (MIT © David Heinemeier Hansson). الخطوط Amiri وReem Kufi تحت رخصة OFL.

## تواصل

[Instagram @imrn.sec](https://instagram.com/imrn.sec) · [X @imrnsec](https://x.com/imrnsec)

---

<details>
<summary>English summary</summary>

Zool OS is a lightweight (~1.9 GB ISO) Sudanese Linux distribution based on Arch Linux with the Hyprland Wayland compositor. "Zool" (زول) is Sudanese Arabic for "person."

Six themes are available (Turath, Khartoum, Meroë Sands, Nile Night, Kush Dawn, Jazeera Green), switchable with `zool-theme`. An experimental Quickshell-based shell is being built alongside the existing Waybar/Wofi/Mako stack, covering a floating top bar, quick settings, launcher, power menu, workspace overview, calendar and media popup, clipboard and emoji tool, and a notification center. It is opt-in (`zool-quickshell-toggle`) and not yet tested on real hardware; it falls back to the existing stack instantly.

Other features: Arabic-first GUI installer, offline prayer times and Hijri date with adhan notification, bundled Arabic fonts, custom GRUB theme and boot animation, an Omarchy-style hierarchical menu (`SUPER + Z`), package pickers for Arch repos and the AUR, in-place updates (`zool-update`), media codecs, and standard desktop applications.

Download the ISO from [Releases](https://github.com/imrnsec/zool-os-arch/releases/latest), write it with `dd` or Rufus in DD mode, boot in UEFI or BIOS mode, then install via `SUPER + Z` → Install Zool OS. The installer erases the selected disk. Build instructions: [`docs/BUILD.md`](docs/BUILD.md).

</details>
