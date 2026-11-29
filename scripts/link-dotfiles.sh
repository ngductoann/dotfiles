#!/usr/bin/env bash
# Một nguồn duy nhất: config terminal + tmux nằm trong repo nvim, ~/.config trỏ symlink về đây.
#   1. Sinh theme alacritty/ghostty/tmux từ palette nvim (scripts/themes.lua)
#   2. Mỗi file trong <dir>/ của repo => ~/.config/<dir>/<cùng đường dẫn>. Thêm file mới không cần sửa script.
#   3. Có <theme>: đổi theme cho cả nvim, alacritty, ghostty, tmux (áp luôn cho tmux + nvim đang mở)
# Dùng: scripts/link-dotfiles.sh [-n] [<theme>]   (-n: chỉ in, không đổi gì)
#   vd: scripts/link-dotfiles.sh gruvbox · theme có sẵn = tên file trong lua/theme/palettes/
# File cũ khác nội dung => backup *.bak.<timestamp>; symlink hỏng trỏ vào repo => xoá.
set -euo pipefail

dirs=(alacritty ghostty tmux)
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
ts=$(date +%Y%m%d%H%M%S)
dry=0
theme=""

themes() { find "$repo/lua/theme/palettes" -name '*.lua' -printf '%f\n' | sed 's/\.lua$//' | sort | paste -sd' '; }
usage() {
	echo "Dùng: $0 [-n] [<theme>]   theme: $(themes)"
	exit "${1:-0}"
}
for a in "$@"; do
	case "$a" in
	-n) dry=1 ;;
	-h | --help) usage ;;
	-*) usage 1 >&2 ;;
	*) theme="$a" ;;
	esac
done
if [[ -n "$theme" && ! -f "$repo/lua/theme/palettes/$theme.lua" ]]; then
	echo "Không có theme \"$theme\"" >&2
	usage 1 >&2
fi

run() { ((dry)) || "$@"; }

# nvim cũ / chưa cài: bỏ qua bước sinh, vẫn link file theme đã có trong repo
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

# 1. Sinh theme trước khi link: palette mới => file theme mới cũng được link luôn
((dry)) || gen || true

# 2. Link
for d in "${dirs[@]}"; do
	[[ -d "$repo/$d" ]] || continue
	while IFS= read -r -d '' src; do
		link "$src" "$cfg/$d/${src#"$repo/$d/"}"
	done < <(find "$repo/$d" -type f -print0 | sort -z)

	# File đã bỏ khỏi repo => symlink cũ thành hỏng, dọn đi
	[[ -d "$cfg/$d" ]] || continue
	while IFS= read -r -d '' l; do
		if [[ "$(readlink "$l")" == "$repo/"* ]]; then
			run rm "$l"
			echo "✗ $l (hỏng)"
		fi
	done < <(find "$cfg/$d" -xtype l -print0)
done

if ((dry)); then
	[[ -n "$theme" ]] && echo "(sẽ đổi theme sang $theme)"
	exit 0
fi

# TPM chưa có => cài để tmux.conf load được plugin
if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
	git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

# 3. Đổi theme (themes.lua tự nạp lại tmux + nvim đang mở), không thì chỉ nạp lại tmux
if [[ -n "$theme" ]]; then
	gen "$theme"
elif [[ -n "${TMUX:-}" ]]; then
	tmux source-file "$cfg/tmux/tmux.conf" && echo "tmux reloaded"
fi
