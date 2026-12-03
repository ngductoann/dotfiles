#!/usr/bin/env bash
# Đổi scheme màu (tinted-theming base16 / base24) cho nvim + toàn bộ rice.
#   scripts/theme.sh                  chọn bằng fuzzel (trong terminal: fzf), scheme đang dùng đánh dấu ●
#   scripts/theme.sh <scheme>         đổi sang <scheme>: "base24/chalk" hoặc chỉ "chalk" (ưu tiên base24)
#   scripts/theme.sh next | prev      scheme kế tiếp / trước đó (theo danh sách)
#   scripts/theme.sh random           scheme ngẫu nhiên
#   scripts/theme.sh list | current   in danh sách / scheme đang dùng
#   scripts/theme.sh reload           sinh lại màu cho scheme đang dùng (sau khi sửa nvim/lua/theme hoặc template)
# Đổi = ghi tên scheme vào ${XDG_STATE_HOME:-~/.local/state}/dotfiles/scheme (ngoài repo => không có git diff; chưa
# có file thì dùng DEFAULT ở nvim/lua/theme/scheme.lua), chạy scripts/themes.lua sinh file màu vào ~/.config/<app>/
# (cũng ngoài repo), rồi nạp lại app đang chạy:
#   nvim (mọi instance, qua socket) · tmux · sway + waybar · dunst · ghostty (SIGUSR2) · btop (SIGUSR2)
#   lazygit: tự nạp lại config khi terminal được focus lại; pane tmux đang chạy lazygit được gửi focus-in luôn
#   alacritty: tự theo dõi file import · yazi: dùng màu theo chỉ số bảng màu terminal => đổi theo ghostty/alacritty
#   app GTK (Thunar…): mở lại.
set -euo pipefail

repo="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd -P)"
scheme_lua="$repo/nvim/lua/theme/scheme.lua"
state="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/scheme"
schemes="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/core/opt/tinted-schemes"

current() { # như M.name ở nvim/lua/theme/scheme.lua: file state, không có thì DEFAULT
	local s=""
	[[ -r "$state" ]] && s=$(<"$state")
	[[ -n "$s" ]] && echo "$s" || sed -n 's/^local DEFAULT = "\(.*\)"$/\1/p' "$scheme_lua"
}
save() { mkdir -p "$(dirname "$state")" && echo "$1" >"$state"; }

list() {
	# Repo schemes chưa tải => themes.lua (vim.pack) tải về
	[[ -d "$schemes" ]] || nvim -l "$repo/scripts/themes.lua" >/dev/null
	(cd "$schemes" && printf '%s\n' base16/*.yaml base24/*.yaml) | sed 's/\.yaml$//'
}

resolve() { # resolve <tên>: "chalk" => "base24/chalk" (có cả hai thì lấy base24)
	local name="${1%.yaml}" all
	all=$(list)
	if grep -qxF "$name" <<<"$all"; then
		echo "$name"
	elif grep -qxF "base24/$name" <<<"$all"; then
		echo "base24/$name"
	elif grep -qxF "base16/$name" <<<"$all"; then
		echo "base16/$name"
	else
		echo "Không có scheme \"$1\" (xem: $0 list)" >&2
		return 1
	fi
}

notify() { command -v dunstify >/dev/null && dunstify -a theme -h string:x-dunst-stack-tag:theme "$@" || true; }

reload() {
	# nvim đang mở: nạp lại các module theme.* (đọc scheme mới) rồi tô lại. Bỏ package.loaded.theme trước
	# để instance mở từ trước khi có reload() vẫn nạp được bản mới.
	local sock
	for sock in "${XDG_RUNTIME_DIR:-/tmp}"/nvim.*.0; do
		[[ -S "$sock" ]] || continue
		timeout 2 nvim --headless --server "$sock" --remote-expr \
			'luaeval("(function() package.loaded.theme = nil; require(\"theme\").reload() end)()")' \
			>/dev/null 2>&1 || true
	done
	tmux has-session 2>/dev/null && tmux source-file "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf" || true
	[[ -n "${SWAYSOCK:-}" ]] && swaymsg -q reload || true # waybar (swaybar_command) chạy lại theo
	command -v dunstctl >/dev/null && dunstctl reload 2>/dev/null || true
	pkill -USR2 -x ghostty || true # ghostty >= 1.2 nạp lại config khi nhận SIGUSR2
	pkill -USR2 -x btop || true    # btop nạp lại btop.conf + theme khi nhận SIGUSR2
	# lazygit nạp lại config (gồm theme.yml) khi nhận focus-in => gửi cho pane tmux đang chạy lazygit.
	# (lazygit trong popup tmux / ngoài tmux: nạp khi được focus lại)
	local pane
	if tmux has-session 2>/dev/null; then
		for pane in $(tmux list-panes -a -F '#{pane_id} #{pane_current_command}' | awk '$2 == "lazygit" { print $1 }'); do
			tmux send-keys -t "$pane" -l $'\e[I' || true
		done
	fi
}

apply() { # apply <tên>
	local name old
	name=$(resolve "$1")
	old=$(current)
	if [[ "$name" == "$old" ]]; then
		echo "Đang dùng $name"
		return
	fi
	save "$name"
	generate || {
		save "$old" # sinh lỗi => trả lại scheme cũ
		exit 1
	}
	reload
	echo "$old -> $name"
	notify "Theme: $name"
}

generate() { # sinh file màu rice cho scheme trong file state
	local out
	if ! out=$(nvim -l "$repo/scripts/themes.lua" 2>&1); then
		echo "$out" >&2
		notify -u critical "Đổi theme lỗi" "$(tail -n 3 <<<"$out")"
		return 1
	fi
}

step() { # step <+1|-1>: scheme kế bên scheme đang dùng, vòng tròn
	local -a all
	mapfile -t all < <(list)
	local cur i n=${#all[@]}
	cur=$(current)
	for ((i = 0; i < n; i++)); do [[ "${all[i]}" == "$cur" ]] && break; done
	echo "${all[(i + $1 + n) % n]}"
}

pick() {
	local cur choice
	cur=$(current)
	# Đánh dấu scheme đang dùng bằng ●, các dòng khác lùi vào cho thẳng cột
	local marked
	marked=$(list | sed "s|^$cur\$|● $cur|; t; s|^|  |")
	# Trong terminal => fzf. Chạy từ sway thì stdin vẫn là tty của sway (tty1) nhưng stdout không => fuzzel
	if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
		choice=$(fzf --prompt="theme " <<<"$marked") || exit 0
	else
		choice=$(fuzzel --dmenu --prompt="theme  " --placeholder="$cur" --select="● $cur" --lines=15 --width=36 \
			<<<"$marked") || exit 0
	fi
	choice="${choice#● }"
	choice="${choice#  }"
	[[ -n "$choice" ]] && apply "$choice"
}

case "${1:-}" in
"") pick ;;
list) list ;;
current) current ;;
reload) generate && reload && echo "Sinh lại $(current)" ;;
next) apply "$(step 1)" ;;
prev) apply "$(step -1)" ;;
random) apply "$(list | grep -vxF "$(current)" | shuf -n 1)" ;;
-h | --help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//' ;;
*) apply "$1" ;;
esac
