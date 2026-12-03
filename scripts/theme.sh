#!/usr/bin/env bash
# Đổi theme cho toàn bộ rice (nvim, tmux, sway, waybar, ghostty/alacritty, fuzzel, dunst, swaylock, btop, lazygit,
# yazi, fzf, GTK) từ theme base46. Việc sinh + áp + nạp lại do scripts/themes.lua làm; script này chỉ chọn theme.
#   scripts/theme.sh                 chọn bằng fuzzel (theme đang dùng được chọn sẵn, đánh dấu ●)
#   scripts/theme.sh <tên>           đổi sang <tên>
#   scripts/theme.sh next | prev     theme kế tiếp / trước đó (theo thứ tự tên)
#   scripts/theme.sh random          theme ngẫu nhiên (khác theme đang dùng)
#   scripts/theme.sh list | current  in danh sách / theme đang dùng
# Gọi từ: sway $mod+Shift+t (picker). Theme có sẵn = mọi theme base46 (scripts/themes.lua --list).
# Theme đang dùng lưu ở ${XDG_STATE_HOME:-~/.local/state}/dotfiles/theme, file màu sinh vào ~/.config/<app>/ (ngoài
# repo) => đổi theme không tạo git diff.
set -euo pipefail

repo="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd -P)"

themes() { nvim -l "$repo/scripts/themes.lua" --list; }
current() { cat "${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/theme" 2>/dev/null || echo kanagawa; }

notify() { # notify <tiêu đề> [<nội dung>]: thay thông báo cũ của script (không chồng nhiều cái)
	command -v dunstify >/dev/null && dunstify -a theme -h string:x-dunst-stack-tag:theme -i preferences-desktop-theme "$@" || true
}

apply() { # apply <tên>
	local name="$1"
	if ! themes | grep -qxF "$name"; then
		echo "Không có theme \"$name\". Có: $(themes | paste -sd' ')" >&2
		exit 1
	fi
	if [[ "$name" == "$(current)" ]]; then
		echo "Đang dùng $name"
		return
	fi
	notify "󰏘 Đang đổi theme…" "$name"
	if out=$(nvim -l "$repo/scripts/themes.lua" "$name" 2>&1); then
		echo "$out"
		# Sau khi dunst nạp lại màu mới => thông báo cũng mang màu theme mới
		notify "󰏘 Theme: $name" "Mở lại yazi / lazygit / btop để nhận màu mới"
	else
		echo "$out" >&2
		notify -u critical "󰏘 Đổi theme lỗi" "$(tail -n 3 <<<"$out")"
		exit 1
	fi
}

step() { # step <+1|-1>: theme kế bên theme đang dùng, vòng tròn
	local -a list
	mapfile -t list < <(themes)
	local cur i n=${#list[@]}
	cur=$(current)
	for ((i = 0; i < n; i++)); do [[ "${list[i]}" == "$cur" ]] && break; done
	echo "${list[(i + $1 + n) % n]}"
}

pick() {
	local cur choice
	cur=$(current)
	# Đánh dấu theme đang dùng bằng ●, các theme khác lùi vào cho thẳng cột
	choice=$(themes | sed "s|^$cur\$|● $cur|; t; s|^|  |" |
		fuzzel --dmenu --prompt="󰏘 theme  " --placeholder="$cur" --select="● $cur" --lines=15 --width=30) || exit 0
	choice="${choice#● }"
	choice="${choice#  }"
	[[ -n "$choice" ]] && apply "$choice"
}

case "${1:-}" in
"") pick ;;
list) themes ;;
current) current ;;
next) apply "$(step 1)" ;;
prev) apply "$(step -1)" ;;
random) apply "$(themes | grep -vxF "$(current)" | shuf -n 1)" ;;
-h | --help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//' ;;
*) apply "$1" ;;
esac
