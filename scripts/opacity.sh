#!/bin/sh
# Bật/tắt nền trong suốt cho Ghostty + nvim + waybar + tmux (= transparency / glassy của base46).
#   scripts/opacity.sh [toggle|on|off|key]     (mặc định toggle)
#   key: cho phím Ctrl+Shift+O của sway. Đang ở Ghostty/Alacritty => toggle; app khác => gõ lại Ctrl+Shift+O
#        bằng wtype (sway bắt phím cho mọi app, Ghostty không cho keybind chạy lệnh nên phải bắt ở sway)
# Nguồn sự thật: dòng `background-opacity = ...` trong ghostty/config.
#   Ghostty nạp lại khi nhận SIGUSR2 · nvim mới mở đọc dòng này (nvim/init.lua) · nvim đang mở được báo qua socket.
#   alacritty/alacritty.toml (opacity) được ghi theo để Alacritty vẫn khớp nếu còn dùng.
#   waybar: đổi nền thanh (dòng `background-color: … /* opacity.sh */` trong waybar/style.css) giữa
#   alpha(@statusline_bg, 0.9) và @statusline_bg (reload_style_on_change => tự nạp lại).
#   tmux: @transparent (nền thanh = nền terminal thay cho TbFill), tmux.conf cũng tự đọc lúc nạp.
# Gọi từ: sway $mod+o / Ctrl+Shift+O (Ghostty không cho keybind chạy lệnh => bắt phím ở sway)
set -eu

if [ "${1:-}" = key ]; then
	app=$(swaymsg -t get_tree | jq -r '.. | objects | select(.focused? == true) | .app_id // .window_properties.class // empty')
	case "$app" in
	*ghostty* | Alacritty) set -- toggle ;;
	*)
		# wtype đi qua seat của sway => sway bắt lại phím này: gỡ binding trong lúc gõ để không lặp vô hạn
		command -v wtype >/dev/null || exit 0
		swaymsg -q 'unbindsym ctrl+shift+o'
		wtype -M ctrl -M shift -k o -m shift -m ctrl || true
		swaymsg -q 'bindsym ctrl+shift+o exec ~/.config/dotfiles/scripts/opacity.sh key'
		exit 0
		;;
	esac
fi

ON=0.9 # độ đục khi trong suốt

root=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
conf="$root/ghostty/config"

cur=$(sed -n 's/^background-opacity *= *\([0-9.]*\).*/\1/p' "$conf")
[ -n "$cur" ] || {
	echo "$conf: không có dòng background-opacity" >&2
	exit 1
}
transparent=$(awk -v o="$cur" 'BEGIN { print (o < 1) ? "true" : "false" }')

case "${1:-toggle}" in
on) want=true ;;
off) want=false ;;
toggle) [ "$transparent" = true ] && want=false || want=true ;;
*)
	echo "dùng: $0 [toggle|on|off|key]" >&2
	exit 2
	;;
esac
[ "$want" = true ] && new=$ON || new=1.0

# Ghi đè tại chỗ (giữ inode/symlink) rồi báo Ghostty nạp lại config
content=$(sed "s/^background-opacity *= *[0-9.]*/background-opacity = $new/" "$conf")
printf '%s\n' "$content" >"$conf"
pkill -USR2 -x ghostty 2>/dev/null || true

ala="$root/alacritty/alacritty.toml"
if [ -f "$ala" ]; then
	content=$(sed "s/^opacity *= *[0-9.]*/opacity = $new/" "$ala")
	printf '%s\n' "$content" >"$ala"
fi

# waybar: nền thanh (dòng có đánh dấu /* opacity.sh */)
wb="$root/waybar/style.css"
if [ -f "$wb" ]; then
	[ "$want" = true ] && bg="alpha(@statusline_bg, $ON)" || bg="@statusline_bg"
	content=$(sed -E "s|^(\tbackground-color: )[^;]*(; /\* opacity\.sh \*/)\$|\1$bg\2|" "$wb")
	printf '%s\n' "$content" >"$wb"
fi

# tmux đang chạy: nền thanh theo @transparent (format ở tmux/themes/<tên>.conf)
if command -v tmux >/dev/null && tmux info >/dev/null 2>&1; then
	[ "$want" = true ] && t=1 || t=0
	tmux set -g @transparent "$t" \; refresh-client -S 2>/dev/null || true
fi

# nvim đang mở: base46 nạp lại theme với transparency mới (plugins/nvchad.lua)
for sock in "${XDG_RUNTIME_DIR:-/nonexistent}"/nvim.*.0 /tmp/nvim."$(id -un)"/*/nvim.*.0; do
	[ -S "$sock" ] || continue
	timeout 2 nvim --server "$sock" --remote-expr \
		"luaeval('pcall(function() require(\"plugins.nvchad\").set_transparency($want) end)')" >/dev/null 2>&1 &
done
wait

if command -v tmux >/dev/null && tmux info >/dev/null 2>&1; then
	tmux display-message "Opacity: $new" 2>/dev/null || true
fi
