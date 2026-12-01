# dotfiles

Config Neovim, terminal (Alacritty, Ghostty), tmux và desktop i3 (polybar, picom, rofi, dunst), đặt trong `~/.config/dotfiles`.

```
nvim/          => ~/.config/nvim (symlink cả thư mục)
alacritty/     ghostty/  tmux/  yazi/  btop/  lazygit/  fzf/  dircolors/
i3/            polybar/  picom/  rofi/  dunst/  gtk-3.0/  fontconfig/
               => ~/.config/<tên>/* (symlink từng file, thêm file mới không cần sửa script)
bin/           dmenu, dmenu_run => ~/.local/bin (gọi rofi thay dmenu)
applications/  => ~/.local/share/applications (ẩn .desktop thừa khỏi rofi)
x11/           Xresources => ~/.Xresources · xsessionrc => ~/.xsessionrc (env/PATH cho i3, rofi)
scripts/       link-dotfiles.sh · themes.lua · opacity.sh · check.sh
```

Ghi chú từng app:

- i3: cần `autotiling`, `polybar`, `feh` (ảnh nền), `maim` + `xclip` (chụp màn hình), `brightnessctl`, `playerctl`.
- fontconfig: sans = UbuntuSans Nerd Font, monospace = UbuntuMono Nerd Font (cài vào `~/.local/share/fonts`).
- btop: `btop.conf` do btop tự ghi (ngoài repo), chỉ `color_theme` được đặt theo theme.
- fzf: cần `export FZF_DEFAULT_OPTS_FILE=~/.config/fzf/fzfrc` (đã có trong `x11/xsessionrc`; shell cũng phải có).
- dircolors: `eval "$(dircolors -b ~/.config/dircolors/dircolors)"` trong `~/.zshrc`.
- yazi: `y` trong `~/.zshrc` (thoát yazi thì cd theo).

## Cài đặt

```sh
git clone https://github.com/ngductoann/dotfiles.git ~/.config/dotfiles
~/.config/dotfiles/scripts/link-dotfiles.sh          # PC (mặc định): link mọi config · -n: chỉ in, không đổi gì
~/.config/dotfiles/scripts/link-dotfiles.sh -s       # server: chỉ nvim, tmux, yazi
```

Mode (`-s` / `-p`) được nhớ ở `~/.local/state/dotfiles/mode`, lần chạy sau (vd đổi theme) không cần ghi lại.

File cũ khác nội dung được backup thành `*.bak.<timestamp>`.

## yazi

Cài từ repo apt chính thức của yazi:

```sh
curl -fsSL https://yazi-rs.github.io/builds/yazi-keyring.gpg | sudo tee /usr/share/keyrings/yazi-keyring.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/yazi-keyring.gpg] https://yazi-rs.github.io/builds/ stable main' | sudo tee /etc/apt/sources.list.d/yazi.list >/dev/null
sudo apt update && sudo apt install yazi
sudo apt install fd-find jq 7zip ffmpeg poppler-utils imagemagick zoxide   # preview/tìm kiếm (tuỳ chọn)
ln -s /usr/bin/fdfind ~/.local/bin/fd                                       # Debian đặt tên fd là fdfind
```

## Theme

Palette nằm ở `nvim/lua/theme/palettes/`, mọi app (terminal, tmux, i3, rofi, polybar, dunst, btop, lazygit, fzf, yazi, GTK3) lấy màu từ đó qua `scripts/themes.lua`. File theme sinh ra có dòng "đừng sửa tay".

```sh
scripts/link-dotfiles.sh <tên>   # sinh + link + đổi theme cho mọi app, kể cả nvim đang mở
scripts/opacity.sh               # bật/tắt nền trong suốt (Alacritty ctrl+shift+o)
```

## Kiểm tra config Neovim

```sh
scripts/check.sh
```
