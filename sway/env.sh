# shellcheck shell=sh
# Env cho phiên sway, nạp TRƯỚC khi sway chạy: session "Sway" mặc định của sddm chạy /etc/sddm/wayland-session,
# script này nạp ~/.zprofile (shell là zsh) => zsh/zprofile source file này. sddm không nạp ~/.zshrc
# => tự nạp: PATH (nvm, go, ~/.local/bin, cargo), fzf, EDITOR… + biến cho Wayland. Thiếu thì sway, fuzzel và
# mọi app mở từ fuzzel chỉ có PATH tối giản. Chỉ dùng cú pháp POSIX sh. Đổi xong phải logout/login lại.

# ~/.profile (Debian): ~/.local/bin, ~/bin, cargo, EDITOR/VISUAL/TERMINAL
[ -f "$HOME/.profile" ] && . "$HOME/.profile"
# Fedora không có ~/.profile (~/.local/bin do ~/.bashrc thêm, zsh không đọc) => tự thêm nếu thiếu
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac

# nvm: thêm bản node mới nhất đã cài (không source nvm.sh vì chậm và cần bash/zsh)
export NVM_DIR="$HOME/.nvm"
if [ -d "$NVM_DIR/versions/node" ]; then
	node_bin=$(printf '%s\n' "$NVM_DIR"/versions/node/v*/bin | sort -V | tail -n 1)
	[ -d "$node_bin" ] && PATH="$node_bin:$PATH"
	unset node_bin
fi

# cargo (rustup cài với --no-modify-path => không ghi ~/.profile)
case ":$PATH:" in *":$HOME/.cargo/bin:"*) ;; *) [ -d "$HOME/.cargo/bin" ] && PATH="$HOME/.cargo/bin:$PATH" ;; esac

# go
[ -d /usr/local/go/bin ] && PATH="$PATH:/usr/local/go/bin"
PATH="$PATH:${GOPATH:-$HOME/go}/bin"

export PATH
export FZF_DEFAULT_OPTS_FILE="$HOME/.config/fzf/fzfrc"
# lazygit: config.yml (repo) + theme.yml (màu theo theme, sinh ngoài repo bởi scripts/themes.lua), file sau đè file trước
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/theme.yml"

# Biến cho phiên Wayland: setenv = export + ghi tên vào $session_vars, cuối file đẩy hết sang systemd/D-Bus
# => app mở qua D-Bus/systemd (portal, Thunar, dunst…) cũng có. Đây là nơi DUY NHẤT khai báo, thêm biến chỉ sửa ở đây.
session_vars=""
setenv() {
	export "$1=$2"
	session_vars="$session_vars $1"
}

setenv XDG_CURRENT_DESKTOP sway
setenv XDG_SESSION_DESKTOP sway
setenv XDG_SESSION_TYPE wayland

# App ưu tiên chạy native Wayland, không được thì về X11 (XWayland)
setenv MOZ_ENABLE_WAYLAND 1
setenv QT_QPA_PLATFORM "wayland;xcb"
# Qt trên Wayland tự vẽ thanh tiêu đề (CSD) chồng lên viền của sway => tắt
setenv QT_WAYLAND_DISABLE_WINDOWDECORATION 1
setenv SDL_VIDEODRIVER "wayland,x11"
setenv _JAVA_AWT_WM_NONREPARENTING 1
# Electron/Chromium: tự chọn Wayland + bộ gõ text-input-v3 (fcitx5)
setenv ELECTRON_OZONE_PLATFORM_HINT auto

# fcitx5 (phiên X của Debian do im-config đặt qua Xsession; Fedora không có im-config => chỉ đặt ở đây):
# app GTK/Qt dùng IM module, app X qua XWayland dùng XIM
setenv GTK_IM_MODULE fcitx
setenv QT_IM_MODULE fcitx
setenv XMODIFIERS @im=fcitx
setenv SDL_IM_MODULE fcitx

# WAYLAND_DISPLAY/SWAYSOCK chỉ có sau khi sway chạy => /etc/sway/config.d/50-systemd-user.conf đẩy nốt
# shellcheck disable=SC2086
command -v dbus-update-activation-environment >/dev/null &&
	dbus-update-activation-environment --systemd $session_vars
unset session_vars
unset -f setenv
