# ~/.zprofile — يُقرأ فور تسجيل الدخول عبر zsh (سواء من getty أو ssh)
# الإقلاع السريع: إن كنا على tty1 ولم تبدأ جلسة Wayland بعد، نبدأ Hyprland مباشرةً

if [ "$(tty)" = "/dev/tty1" ] && [ -z "${WAYLAND_DISPLAY}" ] && [ -z "${DISPLAY}" ]; then
    export XDG_SESSION_TYPE=wayland
    export XDG_CURRENT_DESKTOP=Hyprland
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    # تعطيل SDL/Qt من محاولة فتح X11
    export SDL_VIDEODRIVER=wayland
    export QT_QPA_PLATFORM=wayland

    if command -v start-hyprland >/dev/null 2>&1; then
        exec start-hyprland
    else
        exec Hyprland
    fi
fi
