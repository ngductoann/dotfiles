#!/usr/bin/env bash
# Menu nguồn của sway ($mod+Shift+e, $mod+Escape): chọn bằng fuzzel --dmenu, cùng giao diện fuzzel/fuzzel.ini.
# Thoát phiên / khởi động lại / tắt máy phải xác nhận thêm một lần. Esc => không làm gì.
# Mỗi dòng: <glyph Nerd Font>  <lệnh>  <mô tả>; chọn theo từ thứ hai (lệnh) nên glyph đổi thoải mái.
set -u

menu() { # menu <prompt> <số dòng> => dòng đã chọn (stdin là danh sách)
	fuzzel --dmenu --prompt="$1  " --lines="$2" --width=28 --placeholder="" 2>/dev/null
}

confirm() { # confirm <hành động>
	[[ "$(printf '%s\n' "  không" "  có" | menu "󰀦 $1?" 2)" == *có ]]
}

choice=$(printf '%s\n' \
	"󰌾  lock      khoá màn hình" \
	"󰒲  suspend   ngủ" \
	"󰍃  logout    thoát sway" \
	"󰜉  reboot    khởi động lại" \
	"󰐥  poweroff  tắt máy" | menu "󰐥 power" 5) || exit 0

read -r _ action _ <<<"$choice"
case "$action" in
lock) loginctl lock-session ;;
suspend) systemctl suspend ;;
logout) confirm "thoát sway" && swaymsg exit ;;
reboot) confirm "khởi động lại" && systemctl reboot ;;
poweroff) confirm "tắt máy" && systemctl poweroff ;;
esac
