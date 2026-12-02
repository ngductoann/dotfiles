#!/usr/bin/env bash
# Cài mọi thứ dotfiles cần trên Debian 13 (trixie): gói apt, yazi (repo apt của yazi), Nerd Font, Neovim >= 0.12,
# phiên sway + sddm làm display manager. Chạy lại bao nhiêu lần cũng được: thứ gì có rồi thì bỏ qua.
# Dùng: scripts/install-packages.sh [-n] [-s | -p]   (-n: chỉ in, không cài gì)
#   -p, --pc      (mặc định) đủ bộ: desktop sway, terminal, nvim, tmux, yazi…
#   -s, --server  chỉ nvim, tmux, yazi và tool dòng lệnh (máy không có GUI)
#   Mode dùng chung với scripts/link-dotfiles.sh (~/.local/state/dotfiles/mode) => không ghi -s/-p thì lấy mode lần trước.
# Thứ tự trên máy mới: scripts/install-packages.sh rồi scripts/link-dotfiles.sh
set -euo pipefail

mode_file="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/mode"
fonts_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
dry=0
mode=""

usage() {
	sed -n '4,7p' "$0" | sed 's/^# \?//'
	exit "${1:-0}"
}
for a in "$@"; do
	case "$a" in
	-n) dry=1 ;;
	-s | --server) mode=server ;;
	-p | --pc) mode=pc ;;
	-h | --help) usage ;;
	*) usage 1 >&2 ;;
	esac
done
[[ -z "$mode" && -f "$mode_file" ]] && mode="$(<"$mode_file")"
[[ "$mode" == server ]] || mode=pc
echo "mode: $mode"

run() { # in lệnh rồi chạy (-n: chỉ in)
	echo "+ $*"
	((dry)) || "$@"
}

# ── Gói apt ──────────────────────────────────────────────────────────────────
# Mỗi dòng một nhóm, ghi chú = ai cần. Neovim không cài từ apt (trixie chỉ có 0.10, config cần vim.pack của 0.12)
base=(
	git curl unzip xz-utils ca-certificates gnupg
	build-essential python3-venv # nvim: tree-sitter build parser, Mason cài tool python
	tmux fzf ripgrep fd-find jq zoxide lazygit btop fastfetch
	7zip ffmpeg poppler-utils imagemagick # preview của yazi
)
desktop=(
	alacritty fontconfig fonts-dejavu
	# sway (sway/, waybar/)
	sway xwayland swaybg swaylock swayidle waybar grim slurp wl-clipboard xdg-desktop-portal-wlr xdg-desktop-portal-gtk
	# dùng chung: launcher, thông báo, phím hệ thống (sway/system.sh), autostart, tiling kiểu dwindle, polkit agent,
	# gõ phím giả (scripts/opacity.sh key: trả Ctrl+Shift+O về app không phải terminal)
	fuzzel dunst brightnessctl playerctl dex autotiling lxpolkit wtype
	pipewire-pulse wireplumber pavucontrol network-manager-gnome
	# bộ gõ tiếng Việt
	fcitx5 fcitx5-unikey fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 fcitx5-frontend-qt5 im-config
	# file manager + mount + keyring
	thunar thunar-volman gvfs gnome-keyring xdg-user-dirs
	# pin laptop (xung đột power-profiles-daemon của KDE/GNOME)
	tlp tlp-rdw
)
# sddm cài riêng với --no-install-recommends: recommends của nó là sddm-theme-debian-breeze => plasma-workspace
# => cả KDE Plasma (~600 gói), kéo theo power-profiles-daemon và gỡ mất tlp. Theme maui chỉ cần QML.
sddm_pkgs=(sddm sddm-theme-debian-maui)
pkgs=("${base[@]}")
[[ "$mode" == pc ]] && pkgs+=("${desktop[@]}")

not_installed() { # in ra các gói chưa cài
	local p
	for p in "$@"; do
		dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed' || echo "$p"
	done
}
mapfile -t missing < <(not_installed "${pkgs[@]}")
mapfile -t missing_sddm < <([[ "$mode" == pc ]] && not_installed "${sddm_pkgs[@]}")
if ((${#missing[@]} + ${#missing_sddm[@]})); then
	run sudo apt-get update
	((${#missing[@]})) && run sudo apt-get install -y "${missing[@]}"
	# sddm hỏi chọn display manager bằng hộp thoại => tắt hộp thoại, tự đặt ở bước sddm bên dưới
	((${#missing_sddm[@]})) && run sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing_sddm[@]}"
else
	echo "= gói apt đủ rồi"
fi

# ── Dọn desktop i3/X11 cũ ──────────────────────────────────────────────────
# Gói của bản i3 (i3, polybar, rofi, picom, feh, maim, xclip…) + DM cũ. Gỡ kèm config (purge, cả gói đã gỡ
# nhưng còn config = trạng thái rc). Không đụng xserver-xorg: sddm chạy greeter trên X.
legacy=(i3 i3-wm i3status i3lock i3blocks polybar rofi picom compton feh nitrogen maim scrot flameshot
	xclip xsel xdotool xss-lock unclutter unclutter-xfixes xinit xorg lightdm lightdm-gtk-greeter)
if [[ "$mode" == pc ]]; then
	mapfile -t old < <(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "${legacy[@]}" 2>/dev/null |
		awk '$1 ~ /^(ii|rc|hi)$/ {print $2}')
	if ((${#old[@]})); then
		run sudo apt-get purge -y "${old[@]}"
	else
		echo "= không còn gói i3/X11 cũ"
	fi
	# Gói desktop đánh dấu manual => autoremove không gỡ nhầm (vd dex trước được cài kèm i3)
	((dry)) || sudo apt-mark manual "${desktop[@]}" >/dev/null 2>&1 || true
	# Thư viện chỉ i3/polybar/picom/feh/maim cần (libanyevent-i3-perl, libconfuse, libconfig, libimlib2…)
	mapfile -t orphans < <(apt-get -s autoremove 2>/dev/null | awk '/^Remv/ {print $2}')
	if ((${#orphans[@]})); then
		echo "  orphan: ${orphans[*]}"
		run sudo apt-get autoremove --purge -y
	fi
fi

# Debian đặt tên fd là fdfind
if ! command -v fd >/dev/null && command -v fdfind >/dev/null; then
	run mkdir -p "$HOME/.local/bin"
	run ln -s "$(command -v fdfind)" "$HOME/.local/bin/fd"
fi

# ── yazi: repo apt chính thức (Debian chưa có) ─────────────────────────────
if ! command -v yazi >/dev/null; then
	key=/usr/share/keyrings/yazi-keyring.gpg
	if [[ ! -f "$key" ]]; then
		echo "+ curl … yazi-keyring.gpg | sudo tee $key"
		((dry)) || curl -fsSL https://yazi-rs.github.io/builds/yazi-keyring.gpg | sudo tee "$key" >/dev/null
	fi
	echo "+ deb … yazi-rs.github.io/builds stable main => /etc/apt/sources.list.d/yazi.list"
	((dry)) || echo "deb [signed-by=$key] https://yazi-rs.github.io/builds/ stable main" |
		sudo tee /etc/apt/sources.list.d/yazi.list >/dev/null
	run sudo apt-get update
	run sudo apt-get install -y yazi
else
	echo "= yazi"
fi

# ── Neovim >= 0.12: bản release chính thức vào /opt, link /usr/local/bin/nvim ─
nvim_ok() {
	local v
	v=$(nvim --version 2>/dev/null | sed -n '1s/^NVIM v\([0-9]*\)\.\([0-9]*\).*/\1 \2/p')
	[[ -n "$v" ]] && read -r major minor <<<"$v" && ((major > 0 || minor >= 12))
}
if nvim_ok; then
	echo "= $(nvim --version | head -n 1)"
else
	tmp=$(mktemp -d)
	trap 'rm -rf -- "$tmp"' EXIT
	run curl -fL -o "$tmp/nvim.tar.gz" https://github.com/neovim/neovim/releases/download/stable/nvim-linux-x86_64.tar.gz
	run sudo rm -rf /opt/nvim-linux-x86_64
	run sudo tar -C /opt -xzf "$tmp/nvim.tar.gz"
	run sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
fi

# Server chỉ cần tới đây
if [[ "$mode" != pc ]]; then
	echo "Xong. Tiếp: scripts/link-dotfiles.sh -s"
	exit 0
fi

# ── Font mono: Maple Mono NF (alacritty, ghostty, sway, waybar, fuzzel, dunst) từ release của subframe7536/maple-font
#    (không có trong nerd-fonts) · Nerd Font khác · Ubuntu* (fontconfig, GTK)
# <tên trong fc-list>=<file release của nerd-fonts>
fonts=("UbuntuSans Nerd Font=UbuntuSans" "UbuntuMono Nerd Font=UbuntuMono")
new_font=0
for f in "${fonts[@]}"; do
	family=${f%%=*} file=${f#*=}
	if [[ -n "$(fc-list ":family=$family" family)" ]]; then
		echo "= $family"
		continue
	fi
	run mkdir -p "$fonts_dir/$file"
	echo "+ curl nerd-fonts/$file.tar.xz | tar -x -C $fonts_dir/$file"
	((dry)) || curl -fL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$file.tar.xz" |
		tar -xJ -C "$fonts_dir/$file"
	new_font=1
done
if [[ -z "$(fc-list ":family=Maple Mono NF" family)" ]]; then
	run mkdir -p "$fonts_dir/MapleMonoNF"
	echo "+ curl maple-font/MapleMono-NF-unhinted.zip | unzip -d $fonts_dir/MapleMonoNF"
	if ((! dry)); then
		tmp=$(mktemp)
		curl -fL -o "$tmp" https://github.com/subframe7536/maple-font/releases/latest/download/MapleMono-NF-unhinted.zip &&
			unzip -qo "$tmp" '*.ttf' LICENSE.txt -d "$fonts_dir/MapleMonoNF"
		rm -f "$tmp"
	fi
	new_font=1
else
	echo "= Maple Mono NF"
fi
((new_font)) && run fc-cache -f "$fonts_dir"

# ── Phiên sway: dùng session "Sway" mặc định, env nạp qua ~/.zprofile => sway/env.sh (link-dotfiles.sh) ──
# Gỡ phiên "Sway (dotfiles)" cũ: sddm word-split Exec (sh -c '...') nên phiên đó không chạy được
session=/usr/share/wayland-sessions/sway-dotfiles.desktop
[[ -e "$session" ]] && run sudo rm "$session"

# ── sddm làm display manager ───────────────────────────────────────────────
# Giống chọn sddm trong hộp thoại của dpkg-reconfigure: file default-display-manager + service display-manager
current_dm=$(cat /etc/X11/default-display-manager 2>/dev/null || true)
dm_service=$(readlink -f /etc/systemd/system/display-manager.service || true)
if [[ "$current_dm" == */sddm && "$dm_service" == */sddm.service ]]; then
	echo "= sddm là display manager"
else
	echo "+ echo $(command -v sddm || echo /usr/bin/sddm) | sudo tee /etc/X11/default-display-manager"
	((dry)) || command -v sddm | sudo tee /etc/X11/default-display-manager >/dev/null
	((dry)) || echo "sddm shared/default-x-display-manager select sddm" | sudo debconf-set-selections
	# --force: ghi đè alias display-manager.service đang trỏ sang DM cũ (lightdm…)
	run sudo systemctl enable --force sddm
	echo "! reboot để chuyển sang sddm"
fi

echo "Xong. Tiếp: scripts/link-dotfiles.sh"
echo "  node (Copilot, LSP qua Mason) cài bằng nvm: https://github.com/nvm-sh/nvm"
