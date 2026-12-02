#!/bin/sh
# GTK3/4 trên Wayland lấy theme, icon, font, cursor từ gsettings (org.gnome.desktop.interface),
# không đọc các khoá này trong gtk-3.0/settings.ini như GTK trên X11. sway/config chạy script này (exec_always)
# để chép từ settings.ini sang => settings.ini vẫn là nguồn duy nhất (app GTK chạy qua XWayland vẫn đọc nó).
ini="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/settings.ini"
[ -f "$ini" ] && command -v gsettings >/dev/null || exit 0

get() { sed -n "s/^$1=//p" "$ini" | head -n 1; }
set_key() { [ -n "$2" ] && gsettings set org.gnome.desktop.interface "$1" "$2"; }

set_key gtk-theme "$(get gtk-theme-name)"
set_key icon-theme "$(get gtk-icon-theme-name)"
set_key font-name "$(get gtk-font-name)"
set_key cursor-size "$(get gtk-cursor-theme-size)"
set_key cursor-theme "$(get gtk-cursor-theme-name)"
# Cursor của sway + app XWayland (thay `seat xcursor_theme` viết cứng trong sway/config)
[ -n "${SWAYSOCK:-}" ] && [ -n "$(get gtk-cursor-theme-name)" ] &&
	swaymsg -q seat '*' xcursor_theme "$(get gtk-cursor-theme-name)" "$(get gtk-cursor-theme-size)"
[ "$(get gtk-enable-animations)" = 0 ] && set_key enable-animations false
[ "$(get gtk-application-prefer-dark-theme)" = 1 ] && set_key color-scheme prefer-dark
exit 0
