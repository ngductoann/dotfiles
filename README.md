# dotfiles

Config Neovim, terminal (Alacritty, Ghostty), tmux và desktop sway (waybar, fuzzel, dunst), đặt trong `~/.config/dotfiles`.

```
nvim/          => ~/.config/nvim (symlink cả thư mục)
alacritty/     ghostty/  tmux/  yazi/  btop/  lazygit/  fzf/  dircolors/  fastfetch/
sway/          swaylock/ waybar/  autostart/  fuzzel/  dunst/  gtk-3.0/  fontconfig/
               => ~/.config/<tên>/* (symlink từng file, thêm file mới không cần sửa script)
bin/           dmenu, dmenu_run (gọi fuzzel thay dmenu) => ~/.local/bin
applications/  => ~/.local/share/applications (ẩn .desktop thừa khỏi launcher)
zsh/zprofile   => ~/.zprofile (session "Sway" của sddm nạp env/PATH từ sway/env.sh)
scripts/       install-packages.sh · link-dotfiles.sh · themes.lua · opacity.sh · check.sh
```

Ghi chú từng app:

- sway: gói do `scripts/install-packages.sh` cài; chọn session "Sway" mặc định ở sddm. sddm chạy
  `/etc/sddm/wayland-session` => zsh đọc `~/.zprofile` => nạp `sway/env.sh` (PATH, nvm, go, biến Wayland, fcitx5).
  `sway/system.sh`: âm lượng, độ sáng, chụp màn hình (grim/slurp), nút thông báo của waybar. `sway/power.sh`: menu nguồn ($mod+Shift+e).
  `sway/lock.sh`: màn hình khoá = swaylock trên ảnh nền làm mờ (ImageMagick, cache ở `~/.cache/sway/lock.png`), vòng tròn theo theme (`swaylock/config`).
  `autostart/` tắt nm-applet bản thường và xwaylandvideobridge.
  App Electron cần `--enable-wayland-ime` (hoặc chạy qua XWayland) để gõ tiếng Việt bằng fcitx5.
- font (install-packages.sh cài vào `~/.local/share/fonts`): terminal + sway/waybar/fuzzel/dunst = Maple Mono NF (release của subframe7536/maple-font),
  fontconfig: sans = UbuntuSans, monospace = UbuntuMono.
- btop: `btop.conf` do btop tự ghi (ngoài repo), chỉ `color_theme` được đặt theo theme.
- fzf: cần `export FZF_DEFAULT_OPTS_FILE=~/.config/fzf/fzfrc` (đã có trong `sway/env.sh`; shell cũng phải có).
- dircolors: `eval "$(dircolors -b ~/.config/dircolors/dircolors)"` trong `~/.zshrc`.
- yazi: `y` trong `~/.zshrc` (thoát yazi thì cd theo).

## Cài đặt

```sh
git clone https://github.com/ngductoann/dotfiles.git ~/.config/dotfiles
~/.config/dotfiles/scripts/install-packages.sh       # gói apt, yazi, Nerd Font, nvim >= 0.12, sddm · -n: chỉ in
~/.config/dotfiles/scripts/link-dotfiles.sh          # PC (mặc định): link mọi config · -n: chỉ in, không đổi gì
~/.config/dotfiles/scripts/link-dotfiles.sh -s       # server: chỉ nvim, tmux, yazi (install-packages.sh -s tương tự)
```

Mode (`-s` / `-p`) được nhớ ở `~/.local/state/dotfiles/mode`, dùng chung cho cả hai script, lần chạy sau không cần ghi lại.

File cũ khác nội dung được backup thành `*.bak.<timestamp>`.

`install-packages.sh` chạy lại bao nhiêu lần cũng được (có rồi thì bỏ qua). Danh sách gói nằm trong script, chia nhóm theo app.
Ngoài apt: yazi lấy từ repo apt của yazi, Neovim là bản release chính thức (`/opt`, chỉ khi `nvim` < 0.12), Nerd Font tải từ
release của nerd-fonts vào `~/.local/share/fonts`. Node (Copilot, LSP) cài riêng bằng nvm.

## Theme

Theme có sẵn, port tĩnh (không cài plugin):

- `gruvbox`, `gruvbox-light` ([gruvbox.nvim](https://github.com/ellisonleao/gruvbox.nvim))
- `kanagawa-wave`, `kanagawa-dragon`, `kanagawa-lotus` ([kanagawa.nvim](https://github.com/rebelot/kanagawa.nvim))
- `everforest-dark`, `everforest-light` ([everforest](https://github.com/sainnhe/everforest), độ tương phản `hard`;
  bản gốc là Vimscript nên `groups/everforest.lua` được dịch máy từng dòng, đổi hard/soft ở `contrast` trong palette)
- `catppuccin-latte`, `catppuccin-frappe`, `catppuccin-macchiato`, `catppuccin-mocha` ([catppuccin/nvim](https://github.com/catppuccin/nvim))
- `tokyonight-storm`, `tokyonight-night`, `tokyonight-moon`, `tokyonight-day` ([tokyonight.nvim](https://github.com/folke/tokyonight.nvim))
- `nightfox`, `dayfox`, `dawnfox`, `duskfox`, `nordfox`, `terafox`, `carbonfox` ([nightfox.nvim](https://github.com/EdenEast/nightfox.nvim))

Cách port:

- `nvim/lua/theme/palettes/<tên>.lua`: bảng màu gốc chép nguyên văn (đúng cấu trúc của plugin) + phần "Tên chung" cho app khác.
- `nvim/lua/theme/groups/`: highlight gốc của plugin (chép nguyên văn) => cú pháp nvim giống hệt bản gốc;
  `nvim/lua/theme/highlights.lua` chỉ thêm group riêng của config (statusline, winbar, picker…).

Mọi app (terminal, tmux, sway, swaylock, waybar, fuzzel, dunst, btop, lazygit, fzf, yazi, GTK3) lấy màu từ palette qua `scripts/themes.lua`. File theme sinh ra có dòng "đừng sửa tay".

Giao diện chung (statusline/winbar nvim, tmux, waybar, yazi): kiểu "viên thuốc" bo tròn, 3 cấp nhấn — viên đặc màu mode
(mode, session, host, vị trí, REC/SYNC), viên nhạt màu nhấn cho mục đang chọn (tab tmux, workspace, file winbar, tab yazi),
còn lại chữ trung tính thẳng trên nền. Waybar = 3 "đảo" nổi bo góc 12 (như fuzzel, dunst), sway luôn có gaps 8 để lộ ảnh nền.
Vai trò màu (`bar_accent`, `bar_soft`, `bar_label`…) ở `M.roles` trong `nvim/lua/theme/init.lua`: đổi một chỗ, mọi app theo.

```sh
scripts/link-dotfiles.sh <tên>   # sinh + link + đổi theme cho mọi app, kể cả nvim đang mở
scripts/opacity.sh               # bật/tắt nền trong suốt (sway $mod+o)
```

## Kiểm tra

```sh
scripts/check.sh   # nvim load không lỗi (headless) · stylua · shellcheck · shfmt · cú pháp shell · sway -C
```

Chạy sau khi sửa config hoặc update nvim. stylua/shellcheck/shfmt lấy từ PATH, không có thì dùng bản Mason cài.

Quy ước format (`.editorconfig`, `stylua.toml`): Lua và shell thụt bằng tab, dòng Lua tối đa 140 cột; JSON/YAML/TOML 2 dấu cách.
Format lại: `stylua .` và `shfmt -w bin/* sway/*.sh scripts/*.sh`.
