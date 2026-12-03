#!/usr/bin/env bash
# Một nguồn duy nhất: mọi config nằm trong repo dotfiles, ~/.config (và vài file ở ~) trỏ symlink về đây.
#   1. nvim/ => symlink cả thư mục ~/.config/nvim (vim.pack ghi nvim-pack-lock.json vào đây).
#      Mỗi file trong <dir>/ còn lại => ~/.config/<dir>/<cùng đường dẫn> (bin/, applications/ => ~/.local/...).
#      Thêm file mới không cần sửa script. home_links: file lẻ => ~/<tên> (zsh/zprofile => ~/.zprofile)
#   2. Sinh file màu của theme đang dùng (scripts/themes.lua) + độ đục (scripts/opacity.sh sync) vào ~/.config/<app>/
#      (file thường, NGOÀI repo; theme / độ đục đang dùng = state ở ~/.local/state/dotfiles/). Có <theme>: đổi theme
#      cho mọi app (áp luôn cho tmux, sway, dunst, Thunar + nvim đang mở)
# Dùng: scripts/link-dotfiles.sh [-n] [-s | -p] [<theme>]   (-n: chỉ in, không đổi gì)
#   -p, --pc      (mặc định) link mọi config: desktop sway + terminal + tmux + nvim + yazi…
#   -s, --server  chỉ nvim, tmux, yazi (máy không có GUI)
#   Mode được nhớ ở ~/.local/state/dotfiles/mode => lần sau (vd đổi theme) không cần gõ lại -s/-p.
#   vd: scripts/link-dotfiles.sh -s kanagawa · theme có sẵn: nvim -l scripts/themes.lua --list
# File cũ khác nội dung => backup *.bak.<timestamp>; symlink hỏng trỏ vào repo => xoá.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mode_file="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/mode"
ts=$(date +%Y%m%d%H%M%S)
dry=0
theme=""
mode=""

usage() {
	echo "Dùng: $0 [-n] [-s|--server | -p|--pc] [<theme>]   theme: nvim -l scripts/themes.lua --list"
	exit "${1:-0}"
}
for a in "$@"; do
	case "$a" in
	-n) dry=1 ;;
	-s | --server) mode=server ;;
	-p | --pc) mode=pc ;;
	-h | --help) usage ;;
	-*) usage 1 >&2 ;;
	*) theme="$a" ;;
	esac
done

# Không ghi -s/-p => dùng mode lần trước, chưa có thì pc
[[ -z "$mode" && -f "$mode_file" ]] && mode="$(<"$mode_file")"
[[ "$mode" == server ]] || mode=pc

dir_links=(nvim) # link nguyên thư mục
# dirs: thư mục trong repo => thư mục đích, link từng file bên trong
declare -A dirs=([tmux]=$cfg/tmux [yazi]=$cfg/yazi)
declare -A home_links=() # file lẻ trong repo => ~/<tên>
if [[ "$mode" == pc ]]; then
	for d in fastfetch alacritty ghostty sway swaylock waybar autostart dunst fuzzel fontconfig btop lazygit fzf dircolors gtk-3.0; do
		dirs[$d]=$cfg/$d
	done
	dirs[bin]=$HOME/.local/bin                                           # dmenu => fuzzel
	dirs[applications]=${XDG_DATA_HOME:-$HOME/.local/share}/applications # ẩn .desktop thừa khỏi launcher
	home_links["zsh/zprofile"]=.zprofile                                 # session "Sway" của sddm nạp sway/env.sh
fi
# Phiên "Sway (dotfiles)" cũ (sddm word-split Exec => không chạy được) => nhắc gỡ (cần root)
if [[ -e /usr/share/wayland-sessions/sway-dotfiles.desktop ]]; then
	echo "! còn phiên sway-dotfiles cũ: sudo rm /usr/share/wayland-sessions/sway-dotfiles.desktop (hoặc chạy scripts/install-packages.sh)"
fi
echo "mode: $mode"

run() { ((dry)) || "$@"; }

# nvim cũ / chưa cài: bỏ qua bước sinh (app dùng màu mặc định tới khi chạy lại)
gen() { # gen [<theme>]
	if ! nvim -l "$repo/scripts/themes.lua" "$@"; then
		echo "! không chạy được scripts/themes.lua (cần nvim >= 0.11)" >&2
		return 1
	fi
}

link() { # link <đường dẫn tuyệt đối trong repo> <đích>
	local src="$1" dst="$2"
	if [[ -L "$dst" && "$(readlink -f "$dst")" == "$src" ]]; then
		echo "= $dst"
		return
	fi
	run mkdir -p "$(dirname "$dst")"
	if [[ -f "$dst" && ! -L "$dst" ]] && cmp -s "$src" "$dst"; then
		run rm "$dst" # giống hệt repo => khỏi backup
	elif [[ -e "$dst" || -L "$dst" ]]; then
		run mv "$dst" "$dst.bak.$ts"
		echo "  backup: $dst.bak.$ts"
	fi
	run ln -s "$src" "$dst"
	echo "→ $dst -> $src"
}

if ((! dry)); then
	mkdir -p "$(dirname "$mode_file")"
	echo "$mode" >"$mode_file"
fi

# 1. Link
for d in "${dir_links[@]}"; do
	dst="$cfg/$d"
	if [[ -L "$dst" && "$(readlink -f "$dst")" == "$repo/$d" ]]; then
		echo "= $dst"
		continue
	fi
	if [[ -e "$dst" || -L "$dst" ]]; then
		run mv "$dst" "$dst.bak.$ts"
		echo "  backup: $dst.bak.$ts"
	fi
	run ln -s "$repo/$d" "$dst"
	echo "→ $dst -> $repo/$d"
done

# swaylock/, fzf/, btop/ chỉ có file sinh (ngoài repo) => thư mục repo có thể không còn, vẫn dọn symlink cũ ở đích
for d in $(printf '%s\n' "${!dirs[@]}" | sort); do
	dst="${dirs[$d]}"
	if [[ -d "$repo/$d" ]]; then
		while IFS= read -r -d '' src; do
			link "$src" "$dst/${src#"$repo/$d/"}"
		done < <(find "$repo/$d" -type f ! -name '*.sw?' ! -name '*~' -print0 | sort -z) # bỏ file swap/backup của vim
	fi

	# File đã bỏ khỏi repo => symlink cũ thành hỏng, dọn đi
	[[ -d "$dst" ]] || continue
	while IFS= read -r -d '' l; do
		if [[ "$(readlink "$l")" == "$repo/"* ]]; then
			run rm "$l"
			echo "✗ $l (hỏng)"
			((dry)) || rmdir --ignore-fail-on-non-empty "$(dirname "$l")" # vd themes/ cũ chỉ chứa symlink
		fi
	done < <(find "$dst" -xtype l -print0)
done

for f in "${!home_links[@]}"; do
	link "$repo/$f" "$HOME/${home_links[$f]}"
done

if ((dry)); then
	[[ -n "$theme" ]] && echo "(sẽ đổi theme sang $theme)"
	exit 0
fi

# TPM chưa có => cài để tmux.conf load được plugin
if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
	git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

# 2. File màu + độ đục (ngoài repo). Có <theme>: đổi theme (themes.lua tự nạp lại tmux + nvim đang mở), không thì
# sinh lại theme đang dùng rồi nạp lại tmux
"$repo/scripts/opacity.sh" sync
if [[ -n "$theme" ]]; then
	gen "$theme"
else
	gen || true
	if [[ -n "${TMUX:-}" ]]; then
		tmux source-file "$cfg/tmux/tmux.conf" && echo "tmux reloaded"
	fi
fi
