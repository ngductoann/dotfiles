#!/usr/bin/env bash
# Cài mọi thứ dotfiles cần trên Debian 13 (trixie) hoặc Fedora (>= 45; bản Sway Spin hay bản khác đều được):
# gói hệ thống, zsh (login shell) + oh-my-zsh + powerlevel10k + plugin, yazi, Neovim >= 0.12, tree-sitter CLI >= 0.26,
# tool dev (Docker Engine, OpenJDK 21 + 25, Maven, Gradle, C/C++, Go, Rust, nvm + Node LTS); PC thêm ghostty,
# Nerd Font + Maple Mono NF (luôn theo bản mới nhất), phiên sway + sddm làm display manager (máy chưa có DM khác).
# Chạy lại bao nhiêu lần cũng được: thứ gì có rồi thì bỏ qua.
# Dùng: scripts/install-packages.sh [-n] [-s | -p]   (-n: chỉ in, không cài gì)
#   -p, --pc      (mặc định) đủ bộ: desktop sway, terminal, nvim, tmux, yazi…
#   -s, --server  bỏ phần desktop: nvim, tmux, yazi, zsh, tool dev và tool dòng lệnh (máy không có GUI)
#   Mode dùng chung với scripts/link-dotfiles.sh (~/.local/state/dotfiles/mode) => không ghi -s/-p thì lấy mode lần trước.
# Thứ tự trên máy mới: scripts/install-packages.sh rồi scripts/link-dotfiles.sh
set -euo pipefail

mode_file="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/mode"
fonts_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
dry=0
mode=""

usage() {
	sed -n '7,10p' "$0" | sed 's/^# \?//'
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

# Distro: Debian (và họ hàng có ID_LIKE=debian) hoặc Fedora
# shellcheck disable=SC1091
. /etc/os-release
case " $ID ${ID_LIKE:-} " in
*" fedora "*) distro=fedora ;;
*" debian "*) distro=debian ;;
*)
	echo "! chỉ hỗ trợ Debian / Fedora (máy này: $ID)" >&2
	exit 1
	;;
esac
echo "mode: $mode · distro: $distro"

run() { # in lệnh rồi chạy (-n: chỉ in)
	echo "+ $*"
	((dry)) || "$@"
}

ver_ge() { [[ "$(printf '%s\n' "$1" "$2" | sort -V | head -n 1)" == "$2" ]]; } # ver_ge <a> <b>: a >= b
# Tên kiến trúc trong file release (Debian tải nvim, tree-sitter từ GitHub)
case "$(uname -m)" in
aarch64 | arm64) nvim_arch=arm64 ts_arch=arm64 go_arch=arm64 ;;
*) nvim_arch=x86_64 ts_arch=x64 go_arch=amd64 ;;
esac
user=$(id -un)
work=$(mktemp -d) # file tải tạm
trap 'rm -rf -- "$work"' EXIT

latest_tag() { # latest_tag <owner/repo>: tag release mới nhất trên GitHub (theo redirect, không tốn quota API); mất mạng => rỗng
	curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" 2>/dev/null |
		sed -n 's|.*/releases/tag/||p' || true
}

# ── Gói hệ thống ─────────────────────────────────────────────────────────────
# Mỗi dòng một nhóm, ghi chú = ai cần. Fedora: chỉ dùng gói của repo Fedora (kể cả neovim, tree-sitter-cli), trừ thứ Fedora không có.
# Debian: neovim, tree-sitter CLI không cài từ apt (trixie chỉ có nvim 0.10 / tree-sitter 0.22; config cần vim.pack
# của nvim 0.12, nvim-treesitter nhánh main cần tree-sitter >= 0.26) => bước riêng ở dưới.
if [[ "$distro" == debian ]]; then
	base=(
		git curl unzip xz-utils ca-certificates gnupg zsh
		build-essential python3-venv # nvim: tree-sitter build parser, Mason cài tool python
		tmux fzf ripgrep fd-find jq zoxide lazygit btop fastfetch
		7zip ffmpeg poppler-utils imagemagick # preview của yazi
	)
	# Gradle, Go, Rust, nvm, Docker: bước riêng ở dưới (apt chỉ có Gradle 4.4, Go cũ; Docker từ repo của Docker)
	dev=(
		gdb cmake ninja-build pkg-config clang llvm lldb clang-format clang-tidy valgrind # C/C++
		# java mặc định = 25 (update-alternatives chọn bản ưu tiên cao nhất)
		openjdk-21-jdk openjdk-25-jdk maven
	)
	desktop=(
		fontconfig fonts-dejavu # terminal: ghostty (bước riêng ở dưới)
		# sway (sway/, waybar/)
		sway xwayland swaybg swaylock swayidle waybar grim slurp wl-clipboard xdg-desktop-portal-wlr xdg-desktop-portal-gtk
		# dùng chung: launcher, thông báo, phím hệ thống (sway/system.sh), autostart, tiling kiểu dwindle, polkit agent
		fuzzel dunst brightnessctl playerctl dex autotiling lxpolkit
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
else
	# Tên khác Debian: Xwayland, Thunar, dex-autostart, pipewire-pulseaudio, network-manager-applet, fcitx5-gtk3…
	# yazi, ghostty: bước riêng ở dưới (repo Fedora chưa có thì COPR). autotiling: Fedora không có => bỏ, sway tách
	# cửa sổ theo kiểu mặc định ($mod+b / $mod+v)
	base=(
		git curl unzip xz ca-certificates gnupg2 zsh 'dnf-command(copr)' 'dnf-command(config-manager)' neovim tree-sitter-cli
		gcc gcc-c++ make python3 # nvim: tree-sitter build parser, Mason cài tool python (venv có sẵn trong python3)
		tmux fzf ripgrep fd-find jq zoxide lazygit btop fastfetch
		7zip ffmpeg-free poppler-utils ImageMagick # preview của yazi
	)
	# Gradle, nvm, Docker: bước riêng ở dưới (Fedora không có Gradle; Docker từ repo của Docker)
	dev=(
		gdb cmake ninja-build pkgconf-pkg-config clang llvm lldb clang-tools-extra valgrind # C/C++
		java-21-openjdk-devel java-25-openjdk-devel maven
		golang rustup # rustup: chỉ có rustup-init, toolchain cài vào ~/.cargo ở bước Rust
	)
	desktop=(
		fontconfig dejavu-sans-fonts dejavu-sans-mono-fonts # terminal: ghostty (bước riêng ở dưới)
		# sway (sway/, waybar/)
		sway xorg-x11-server-Xwayland swaybg swaylock swayidle waybar grim slurp wl-clipboard
		xdg-desktop-portal-wlr xdg-desktop-portal-gtk
		# dùng chung: launcher, thông báo, phím hệ thống (sway/system.sh), autostart, tiling kiểu dwindle,
		# polkit agent (Fedora không có lxpolkit => agent của LXQt, Sway Spin cũng dùng nó)
		fuzzel dunst brightnessctl playerctl dex-autostart lxqt-policykit
		pipewire-pulseaudio wireplumber pavucontrol network-manager-applet nm-connection-editor
		# bộ gõ tiếng Việt (không có im-config: biến IM đặt ở sway/env.sh, fcitx5 do sway/config chạy)
		fcitx5 fcitx5-unikey fcitx5-gtk3 fcitx5-gtk4 fcitx5-qt5 fcitx5-qt6
		# file manager + mount + keyring
		Thunar thunar-volman gvfs gnome-keyring xdg-user-dirs
		# pin laptop: không cài TLP, dùng tuned / tuned-ppd có sẵn của Fedora (TLP xung đột với chúng)
	)
	# install_weak_deps=False: không kéo theme breeze / KDE theo sddm (Sway Spin có sẵn sddm thì bỏ qua).
	# sddm cần một gói greeter display server (x11 / weston / plasma / sway, loại trừ nhau) => chỉ định bản sway
	# như Sway Spin, không để dnf chọn đại (có thể kéo Xorg hoặc weston)
	sddm_pkgs=(sddm sddm-wayland-sway)
fi
pkgs=("${base[@]}" "${dev[@]}")
[[ "$mode" == pc ]] && pkgs+=("${desktop[@]}")

not_installed() { # in ra các gói chưa cài
	local p
	for p in "$@"; do
		if [[ "$distro" == debian ]]; then
			dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed' || echo "$p"
		else
			rpm -q --quiet --whatprovides "$p" 2>/dev/null || echo "$p" # --whatprovides: hiểu cả 'dnf-command(copr)'
		fi
	done
}

# Display manager: đã bật DM khác (gdm, lightdm…) thì giữ nó, không cài / chuyển sang sddm. Chưa có DM nào => sddm
dm_service=$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)
other_dm=""
[[ -e "$dm_service" && "$dm_service" != */sddm.service ]] && other_dm=$(basename "$dm_service" .service)

mapfile -t missing < <(not_installed "${pkgs[@]}")
mapfile -t missing_sddm < <([[ "$mode" == pc && -z "$other_dm" ]] && not_installed "${sddm_pkgs[@]}")
if ((${#missing[@]} + ${#missing_sddm[@]})); then
	if [[ "$distro" == debian ]]; then
		run sudo apt-get update
		((${#missing[@]})) && run sudo apt-get install -y "${missing[@]}"
		# sddm hỏi chọn display manager bằng hộp thoại => tắt hộp thoại, tự đặt ở bước sddm bên dưới
		((${#missing_sddm[@]})) && run sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing_sddm[@]}"
	else
		# --skip-unavailable: gói repo không có (đổi tên giữa các bản Fedora) thì bỏ qua thay vì hỏng cả lượt, báo ở dưới
		((${#missing[@]})) && run sudo dnf install -y --skip-unavailable "${missing[@]}"
		((${#missing_sddm[@]})) && run sudo dnf install -y --setopt=install_weak_deps=False "${missing_sddm[@]}"
	fi
	if ((! dry)); then
		mapfile -t still < <(not_installed "${pkgs[@]}")
		((${#still[@]})) && echo "! repo không có, đã bỏ qua: ${still[*]}"
	fi
else
	echo "= gói hệ thống đủ rồi"
fi

# ── Dọn desktop i3/X11 cũ (Debian) ──────────────────────────────────────────
# Gói của bản i3 (i3, polybar, rofi, picom, feh, maim, xclip…) + DM cũ. Gỡ kèm config (purge, cả gói đã gỡ
# nhưng còn config = trạng thái rc). Không đụng xserver-xorg: sddm chạy greeter trên X.
legacy=(i3 i3-wm i3status i3lock i3blocks polybar rofi picom compton feh nitrogen maim scrot flameshot
	xclip xsel xdotool xss-lock unclutter unclutter-xfixes xinit xorg)
# lightdm đang là DM thì giữ (không chuyển sang sddm, xem trên)
[[ "$other_dm" == lightdm ]] || legacy+=(lightdm lightdm-gtk-greeter)
if [[ "$distro" == debian && "$mode" == pc ]]; then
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

# ── yazi, ghostty: không phải lúc nào cũng có trong repo chính thức ───────────
if [[ "$distro" == fedora ]]; then
	extra() { # extra <gói> <COPR>: repo Fedora có thì cài từ đó, không thì mới bật COPR (đã có lệnh thì bỏ qua)
		if command -v "$1" >/dev/null; then
			echo "= $1"
		elif [[ -n "$(dnf repoquery -q --latest-limit=1 "$1" 2>/dev/null)" ]]; then
			run sudo dnf install -y "$1"
		else
			run sudo dnf copr enable -y "$2"
			run sudo dnf install -y "$1"
		fi
	}
	extra yazi lihaohong/yazi # COPR mà tài liệu cài đặt của yazi chỉ tới
	if [[ "$mode" == pc ]]; then
		extra ghostty scottames/ghostty # $term của sway/config; COPR do ghostty.org chỉ tới
	fi
elif ! command -v yazi >/dev/null; then
	# Debian: repo apt chính thức của yazi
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
# Debian: apt chưa có ghostty => gói .deb cho bản Debian này (trixie…) từ release của mkasberg/ghostty-ubuntu.
# Không phải repo apt => không tự cập nhật: muốn lên bản mới thì gỡ ghostty rồi chạy lại script
if [[ "$distro" == debian && "$mode" == pc ]]; then
	if command -v ghostty >/dev/null; then
		echo "= ghostty"
	else
		deb_arch=$(dpkg --print-architecture)
		echo "+ curl ghostty-ubuntu/ghostty_…_${deb_arch}_${VERSION_CODENAME}.deb => sudo apt-get install"
		if ((! dry)); then
			url=$(curl -fsSL https://api.github.com/repos/mkasberg/ghostty-ubuntu/releases/latest |
				grep -o "https://[^\"]*_${deb_arch}_${VERSION_CODENAME}\.deb" | head -n 1 || true)
			if [[ -n "$url" ]]; then
				deb_dir=$(mktemp -d)
				curl -fL -o "$deb_dir/ghostty.deb" "$url"
				sudo apt-get install -y "$deb_dir/ghostty.deb"
				rm -rf -- "$deb_dir"
			else
				echo "! ghostty-ubuntu không có gói cho $VERSION_CODENAME/$deb_arch: cài tay ghostty" >&2
			fi
		fi
	fi
fi

# ── Neovim >= 0.12 ───────────────────────────────────────────────────────────
# Fedora: gói neovim của repo (đã cài ở trên). Debian: bản release chính thức vào /opt, link /usr/local/bin/nvim
# (đứng trước /usr/bin trong PATH)
nvim_ok() {
	local v
	v=$(nvim --version 2>/dev/null | sed -n '1s/^NVIM v\([0-9.]*\).*/\1/p')
	[[ -n "$v" ]] && ver_ge "$v" 0.12
}
if nvim_ok; then
	echo "= $(nvim --version | head -n 1)"
elif [[ "$distro" == fedora ]]; then
	((dry)) || echo "! neovim của Fedora < 0.12 (config cần vim.pack): cần Fedora >= 45" >&2
else
	run curl -fL -o "$work/nvim.tar.gz" "https://github.com/neovim/neovim/releases/download/stable/nvim-linux-$nvim_arch.tar.gz"
	run sudo rm -rf "/opt/nvim-linux-$nvim_arch"
	run sudo tar -C /opt -xzf "$work/nvim.tar.gz"
	run sudo ln -sf "/opt/nvim-linux-$nvim_arch/bin/nvim" /usr/local/bin/nvim
fi

# ── tree-sitter CLI >= 0.26: nvim-treesitter (nhánh main) dùng để build parser, thiếu thì nvim bỏ qua không báo ──
# Fedora: gói tree-sitter-cli (đã cài ở trên). Debian: binary release chính thức vào ~/.local/bin
ts_ok() {
	local v
	v=$(tree-sitter --version 2>/dev/null | sed -n '1s/^tree-sitter \([0-9.]*\).*/\1/p')
	[[ -n "$v" ]] && ver_ge "$v" 0.26
}
if ts_ok; then
	echo "= $(tree-sitter --version | head -n 1)"
elif [[ "$distro" == fedora ]]; then
	((dry)) || echo "! tree-sitter-cli của Fedora < 0.26 (nvim-treesitter cần): cần Fedora >= 45" >&2
else
	run mkdir -p "$HOME/.local/bin"
	echo "+ curl tree-sitter-linux-$ts_arch.gz | gunzip > ~/.local/bin/tree-sitter"
	if ((! dry)); then
		curl -fL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$ts_arch.gz" |
			gunzip >"$HOME/.local/bin/tree-sitter.tmp"
		chmod +x "$HOME/.local/bin/tree-sitter.tmp"
		mv "$HOME/.local/bin/tree-sitter.tmp" "$HOME/.local/bin/tree-sitter"
	fi
fi

# ── zsh: oh-my-zsh + powerlevel10k + plugin mà zsh/zshrc dùng ───────────────
# Clone thẳng, không chạy install.sh của oh-my-zsh (nó thay ~/.zshrc, đổi shell). ~/.zshrc, ~/.p10k.zsh: link-dotfiles.sh.
# Đã có thì bỏ qua: oh-my-zsh tự hỏi cập nhật (omz update), plugin / p10k: git -C <thư mục> pull
omz="$HOME/.oh-my-zsh"
zsh_repos=(
	"$omz=ohmyzsh/ohmyzsh"
	"$omz/custom/themes/powerlevel10k=romkatv/powerlevel10k"
	"$omz/custom/plugins/zsh-autosuggestions=zsh-users/zsh-autosuggestions"
	"$omz/custom/plugins/fast-syntax-highlighting=zdharma-continuum/fast-syntax-highlighting"
)
for r in "${zsh_repos[@]}"; do
	dir=${r%=*} src=${r##*=}
	if [[ -d "$dir" ]]; then
		echo "= ${dir/#"$HOME"/\~}"
	else
		run git clone --depth 1 "https://github.com/$src.git" "$dir"
	fi
done

# zsh làm login shell (Fedora mặc định bash). PC: sddm chạy session bằng login shell, env của phiên sway nạp qua
# ~/.zprofile => cũng phải là zsh
if [[ "$(getent passwd "$user" | cut -d: -f7)" == */zsh ]]; then
	echo "= login shell zsh"
else
	run sudo usermod -s "$(command -v zsh || echo /usr/bin/zsh)" "$user"
	echo "! login shell đổi sang zsh: logout/login lại"
fi

# ── Docker Engine: repo chính thức của Docker (docker-ce + buildx + compose plugin) ─────────────────────────────
docker_pkgs=(docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin)
mapfile -t missing_docker < <(not_installed "${docker_pkgs[@]}")
if ((${#missing_docker[@]} == 0)); then
	echo "= docker"
elif [[ "$distro" == debian ]]; then
	key=/etc/apt/keyrings/docker.asc
	if [[ ! -f "$key" ]]; then
		run sudo install -m 0755 -d /etc/apt/keyrings
		echo "+ curl download.docker.com/linux/debian/gpg | sudo tee $key"
		((dry)) || curl -fsSL https://download.docker.com/linux/debian/gpg | sudo tee "$key" >/dev/null
	fi
	docker_src=/etc/apt/sources.list.d/docker.sources
	if [[ ! -f "$docker_src" ]]; then
		echo "+ download.docker.com/linux/debian $VERSION_CODENAME stable => $docker_src"
		((dry)) || printf '%s\n' "Types: deb" "URIs: https://download.docker.com/linux/debian" "Suites: $VERSION_CODENAME" \
			"Components: stable" "Architectures: $(dpkg --print-architecture)" "Signed-By: $key" |
			sudo tee "$docker_src" >/dev/null
	fi
	run sudo apt-get update
	run sudo apt-get install -y "${missing_docker[@]}"
else
	[[ -f /etc/yum.repos.d/docker-ce.repo ]] ||
		run sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
	run sudo dnf install -y "${missing_docker[@]}"
fi
systemctl is-enabled --quiet docker 2>/dev/null || run sudo systemctl enable --now docker
# Chạy docker không cần sudo
if ! id -nG "$user" | tr ' ' '\n' | grep -qx docker; then
	run sudo usermod -aG docker "$user"
	echo "! đã thêm $user vào group docker: logout/login lại"
fi

# ── Gradle: bản mới nhất từ services.gradle.org vào /opt, link /usr/local/bin/gradle (apt chỉ có 4.4, Fedora không có) ──
if [[ -x /usr/local/bin/gradle ]]; then
	echo "= gradle $(readlink -f /usr/local/bin/gradle | sed -n 's|^/opt/gradle-\([^/]*\)/.*|\1|p')"
else
	gradle_ver=$(curl -fsSL https://services.gradle.org/versions/current 2>/dev/null |
		sed -n 's/^ *"version" *: *"\([^"]*\)".*/\1/p' || true)
	if [[ -z "$gradle_ver" ]]; then
		echo "! không lấy được bản Gradle mới nhất (mạng?)" >&2
	else
		run curl -fL -o "$work/gradle.zip" "https://services.gradle.org/distributions/gradle-$gradle_ver-bin.zip"
		run sudo unzip -qo "$work/gradle.zip" -d /opt
		run sudo ln -sf "/opt/gradle-$gradle_ver/bin/gradle" /usr/local/bin/gradle
	fi
fi

# ── Go: Fedora dùng gói golang (đã cài ở trên). Debian: bản release chính thức vào /usr/local/go (apt có bản cũ) ──
if [[ "$distro" == debian ]]; then
	if [[ -x /usr/local/go/bin/go ]]; then
		echo "= $(/usr/local/go/bin/go version)"
	else
		go_ver=$(curl -fsSL 'https://go.dev/VERSION?m=text' 2>/dev/null | head -n 1 || true)
		if [[ -z "$go_ver" ]]; then
			echo "! không lấy được bản Go mới nhất (mạng?)" >&2
		else
			run curl -fL -o "$work/go.tar.gz" "https://go.dev/dl/$go_ver.linux-$go_arch.tar.gz"
			run sudo tar -C /usr/local -xzf "$work/go.tar.gz"
		fi
	fi
fi

# ── Rust: rustup + toolchain stable vào ~/.cargo (PATH: zsh/zshrc, sway/env.sh => --no-modify-path) ──────────
# Fedora: rustup-init của gói rustup (đã cài ở trên). Debian: script chính thức sh.rustup.rs
if [[ -x "$HOME/.cargo/bin/rustup" ]]; then
	echo "= rustup ($("$HOME/.cargo/bin/rustc" --version 2>/dev/null || echo "chưa có toolchain"))"
elif [[ "$distro" == fedora ]]; then
	run rustup-init -y --no-modify-path
else
	echo "+ curl https://sh.rustup.rs | sh -s -- -y --no-modify-path"
	((dry)) || curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path
fi

# ── nvm + Node LTS (Copilot, LSP qua Mason): clone tag mới nhất vào ~/.nvm (zsh/zshrc nạp, sway/env.sh thêm PATH) ──
if [[ -s "$HOME/.nvm/nvm.sh" ]]; then
	echo "= nvm"
else
	nvm_tag=$(latest_tag nvm-sh/nvm)
	nvm_args=()
	[[ -n "$nvm_tag" ]] && nvm_args=(--branch "$nvm_tag")
	run git clone --depth 1 "${nvm_args[@]}" https://github.com/nvm-sh/nvm.git "$HOME/.nvm"
fi
if compgen -G "$HOME/.nvm/versions/node/v*" >/dev/null; then
	echo "= node $(printf '%s\n' "$HOME"/.nvm/versions/node/v* | sort -V | tail -n 1 | xargs basename)"
else
	echo "+ nvm install --lts"
	((dry)) || bash -c '. "$HOME/.nvm/nvm.sh" && nvm install --lts'
fi

# Server chỉ cần tới đây
if [[ "$mode" != pc ]]; then
	echo "Xong. Tiếp: scripts/link-dotfiles.sh -s"
	exit 0
fi

# ── Font: Nerd Font từ release của ryanoasis/nerd-fonts (bản tải của nerdfonts.com): UbuntuSans, UbuntuMono
#    (fontconfig, GTK), Cascadia (CaskaydiaCove / CaskaydiaMono), Iosevka, IosevkaTerm + Maple Mono NF (ghostty, sway,
#    waybar, fuzzel, dunst) từ release của subframe7536/maple-font.
#    Luôn theo bản mới nhất: tag đã cài ghi ở <thư mục font>/.version, có release mới hơn thì tải lại
new_font=0
font() { # font <tên trong fc-list> <thư mục trong ~/.local/share/fonts> <owner/repo> <file release>
	local family=$1 dir="$fonts_dir/$2" repo=$3 asset=$4 want have url
	want=$(latest_tag "$repo")
	have=$(cat "$dir/.version" 2>/dev/null || true)
	if [[ -n "$(fc-list ":family=$family" family)" && (-z "$want" || "$want" == "$have") ]]; then
		echo "= $family${have:+ $have}"
		return
	fi
	url="https://github.com/$repo/releases/latest/download/$asset"
	[[ -n "$want" ]] && url="https://github.com/$repo/releases/download/$want/$asset"
	echo "+ curl $repo ${want:-latest}/$asset => ${dir/#"$HOME"/\~}"
	((dry)) && return
	if ! curl -fL -o "$work/$asset" "$url"; then
		echo "! tải $asset lỗi, giữ bản cũ" >&2
		return
	fi
	rm -rf -- "$dir"
	mkdir -p "$dir"
	case "$asset" in
	*.tar.xz) tar -xJf "$work/$asset" -C "$dir" ;;
	*.zip) unzip -qo "$work/$asset" '*.ttf' LICENSE.txt -d "$dir" ;;
	esac
	[[ -z "$want" ]] || echo "$want" >"$dir/.version"
	new_font=1
}
font "UbuntuSans Nerd Font" UbuntuSans ryanoasis/nerd-fonts UbuntuSans.tar.xz
font "UbuntuMono Nerd Font" UbuntuMono ryanoasis/nerd-fonts UbuntuMono.tar.xz
font "CaskaydiaCove Nerd Font" CascadiaCode ryanoasis/nerd-fonts CascadiaCode.tar.xz
font "CaskaydiaMono Nerd Font" CascadiaMono ryanoasis/nerd-fonts CascadiaMono.tar.xz
font "Iosevka Nerd Font" Iosevka ryanoasis/nerd-fonts Iosevka.tar.xz
font "IosevkaTerm Nerd Font" IosevkaTerm ryanoasis/nerd-fonts IosevkaTerm.tar.xz
font "Maple Mono NF" MapleMonoNF subframe7536/maple-font MapleMono-NF-unhinted.zip
((new_font)) && run fc-cache -f "$fonts_dir"

# ── Phiên sway: dùng session "Sway" mặc định, env nạp qua ~/.zprofile => sway/env.sh (link-dotfiles.sh) ──
# Gỡ phiên "Sway (dotfiles)" cũ: sddm word-split Exec (sh -c '...') nên phiên đó không chạy được
session=/usr/share/wayland-sessions/sway-dotfiles.desktop
[[ -e "$session" ]] && run sudo rm "$session"

# ── sddm làm display manager (chỉ khi chưa có DM khác) ─────────────────────
if [[ -n "$other_dm" ]]; then
	echo "= display manager: $other_dm (giữ, không cài sddm)"
elif [[ "$distro" == debian ]]; then
	# Giống chọn sddm trong hộp thoại của dpkg-reconfigure: file default-display-manager + service display-manager
	current_dm=$(cat /etc/X11/default-display-manager 2>/dev/null || true)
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
else
	# Sway Spin đã dùng sddm => bước này chỉ có việc khi cài từ bản Fedora khác (Server, Everything…)
	if [[ "$dm_service" == */sddm.service ]]; then
		echo "= sddm là display manager"
	else
		run sudo systemctl enable --force sddm
		echo "! reboot để chuyển sang sddm"
	fi
	[[ "$(systemctl get-default)" == graphical.target ]] || run sudo systemctl set-default graphical.target
fi

echo "Xong. Tiếp: scripts/link-dotfiles.sh"
