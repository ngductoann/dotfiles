#!/bin/sh
# Bật/tắt nền trong suốt cho Alacritty + nvim + polybar (+ tmux, vốn để nền "default" nên tự theo Alacritty).
#   scripts/opacity.sh [toggle|on|off]     (mặc định toggle)
# Nguồn sự thật: dòng `opacity = ...` trong alacritty/alacritty.toml.
#   Alacritty tự nạp lại khi file đổi · nvim mới mở đọc dòng này (nvim/init.lua) · nvim đang mở được báo qua socket.
#   polybar: đổi `background` trong polybar/config.ini giữa ${colors.bg-bar} (mờ, alpha ở scripts/themes.lua) và
#   ${colors.bg} (đục); polybar chạy --reload nên tự nạp lại.
# Gọi từ: Alacritty ctrl+shift+o (Alacritty bắt phím trước tmux/nvim => một phím cho tất cả)
set -eu

ON=0.9 # độ đục khi trong suốt

root=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
conf="$root/alacritty/alacritty.toml"

cur=$(sed -n 's/^opacity *= *\([0-9.]*\).*/\1/p' "$conf")
[ -n "$cur" ] || {
	echo "$conf: không có dòng opacity" >&2
	exit 1
}
transparent=$(awk -v o="$cur" 'BEGIN { print (o < 1) ? "true" : "false" }')

case "${1:-toggle}" in
on) want=true ;;
off) want=false ;;
toggle) [ "$transparent" = true ] && want=false || want=true ;;
*)
	echo "dùng: $0 [toggle|on|off]" >&2
	exit 2
	;;
esac
[ "$want" = true ] && new=$ON || new=1.0

# Ghi đè tại chỗ (giữ inode) để Alacritty chắc chắn thấy thay đổi
content=$(sed "s/^opacity *= *[0-9.]*/opacity = $new/" "$conf")
printf '%s\n' "$content" >"$conf"

# polybar: nền bar
bar="$root/polybar/config.ini"
if [ -f "$bar" ]; then
	[ "$want" = true ] && bg=bg-bar || bg=bg
	content=$(sed -E "s/^background = \\\$\{colors\.bg(-bar)?\}/background = \\\${colors.$bg}/" "$bar")
	printf '%s\n' "$content" >"$bar"
fi

# nvim đang mở: nạp lại colorscheme với transparent mới
for sock in "${XDG_RUNTIME_DIR:-/nonexistent}"/nvim.*.0 /tmp/nvim."$(id -un)"/*/nvim.*.0; do
	[ -S "$sock" ] || continue
	timeout 2 nvim --server "$sock" --remote-expr \
		"luaeval('pcall(function() require(\"theme\").setup({ transparent = $want }) end)')" >/dev/null 2>&1 &
done
wait

if command -v tmux >/dev/null && tmux info >/dev/null 2>&1; then
	tmux display-message "Opacity: $new" 2>/dev/null || true
fi
