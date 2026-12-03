#!/bin/sh
# Bật/tắt nền trong suốt cho Ghostty + Alacritty + nvim + waybar + tmux (= transparency / glassy của base46).
#   scripts/opacity.sh [toggle|on|off|sync|key]     (mặc định toggle)
#   sync: ghi lại file của các app theo state hiện tại (scripts/link-dotfiles.sh gọi), không đổi gì
#   key: cho phím Ctrl+Shift+O của sway. Đang ở Ghostty/Alacritty => toggle; app khác => gõ lại Ctrl+Shift+O
#        bằng wtype (sway bắt phím cho mọi app, Ghostty không cho keybind chạy lệnh nên phải bắt ở sway)
# Nguồn sự thật: ${XDG_STATE_HOME:-~/.local/state}/dotfiles/opacity (1.0 = đục), NGOÀI repo => không có git diff.
#   Sinh từ state (file thường ở ~/.config, ngoài repo): ghostty/opacity (config-file của ghostty/config, nạp lại
#   bằng SIGUSR2) · alacritty/opacity.toml (import, tự nạp lại) · waybar/opacity.css (@bar_bg, SIGUSR2 => nạp lại).
#   nvim mới mở + tmux.conf đọc thẳng state; nvim / tmux đang chạy được báo qua socket.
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

cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/opacity"

cur=$(cat "$state" 2>/dev/null || echo 1.0)
transparent=$(awk -v o="$cur" 'BEGIN { print (o < 1) ? "true" : "false" }')

case "${1:-toggle}" in
on) want=true ;;
off) want=false ;;
toggle) [ "$transparent" = true ] && want=false || want=true ;;
sync) want=$transparent ;;
*)
	echo "dùng: $0 [toggle|on|off|sync|key]" >&2
	exit 2
	;;
esac
[ "$want" = true ] && new=$ON || new=1.0

mkdir -p "$(dirname "$state")"
echo "$new" >"$state"

# put <đường dẫn> <nội dung>: ghi file thường (bản cũ là symlink => gỡ trước để không ghi xuyên vào repo). Chỉ ghi khi
# app đã có config ở ~/.config (mode server: không có ghostty/waybar…)
put() {
	[ -d "$(dirname "$1")" ] || return 0
	[ -L "$1" ] && rm -f "$1"
	printf '%s\n' "$2" >"$1"
}
put "$cfg/ghostty/opacity" "background-opacity = $new"
put "$cfg/alacritty/opacity.toml" "[window]
opacity = $new"
[ "$want" = true ] && bg="alpha(@statusline_bg, $ON)" || bg="@statusline_bg"
put "$cfg/waybar/opacity.css" "@define-color bar_bg $bg;"

[ "${1:-}" = sync ] && exit 0

pkill -USR2 -x ghostty 2>/dev/null || true
pkill -USR2 -x waybar 2>/dev/null || true

# tmux đang chạy: nền thanh theo @transparent (format ở ~/.config/tmux/theme.conf)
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
