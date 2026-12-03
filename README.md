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
scripts/       install-packages.sh · link-dotfiles.sh · themes.lua · theme.sh · opacity.sh · check.sh
```

Ghi chú từng app:

- sway: gói do `scripts/install-packages.sh` cài; chọn session "Sway" mặc định ở sddm. sddm chạy
  `/etc/sddm/wayland-session` => zsh đọc `~/.zprofile` => nạp `sway/env.sh` (PATH, nvm, go, biến Wayland, fcitx5).
  `sway/system.sh`: âm lượng, độ sáng, chụp màn hình (grim/slurp), nút thông báo của waybar. `sway/power.sh`: menu nguồn ($mod+Shift+e).
  `sway/lock.sh`: màn hình khoá = swaylock trên ảnh nền làm mờ (ImageMagick, cache ở `~/.cache/sway/lock.png`), vòng tròn theo theme (`~/.config/swaylock/config`, sinh ngoài repo).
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

Một nguồn màu cho cả nvim và rice: theme [base46](https://github.com/NvChad/base46) của
[NvChad/ui](https://github.com/NvChad/ui) (~98 theme: catppuccin, gruvbox, tokyonight, everforest, kanagawa, nightfox,
rosepine, onedark…).

- nvim: NvChad/ui cấp highlight (base46 + integration cho blink, gitsigns, snacks, dap, neotest…),
  statusline, tabufline (nút toggle đổi bản tối ↔ sáng của theme, đổi luôn cả rice), nvdash (màn hình khởi động),
  theme picker (`<leader>th`), colorify (ô màu hex / LSP), cheatsheet (`<leader>?`), menu chuột phải / `<leader>m`
  (nvzone/menu: mục = phím thật của config) + chọn màu minty (`:Huefy`, `:Shades`). Snacks lo picker (kiểu telescope
  borderless của NvChad), notifier, input (kiểu ô prompt telescope), indent, statuscolumn, toggle…
  Cấu hình ở `nvim/lua/chadrc.lua`, nạp ở `nvim/lua/plugins/nvchad.lua`, menu ở `nvim/lua/plugins/menu.lua`.
- `nvim/lua/theme/init.lua`: mọi màu base_30/base_16 của theme base46 (giữ nguyên tên: `black2`, `lightbg`,
  `statusline_bg`, `nord_blue`…) + "tên chung" (bg, fg, `mode_*`, `search_*`, ansi0–15…) cho group riêng của config
  và template của mọi app.
- `nvim/lua/theme/highlights.lua`: group riêng của config (chip diagnostic/notify, số dòng theo mode, winbar) đặt
  lên trên base46 mỗi lần nạp theme.
- Theme riêng: `nvim/lua/themes/<tên>.lua` theo đúng định dạng base46 (`base_30`, `base_16`, `type`, `polish_hl`).

Mọi app (terminal, tmux, sway, swaylock, waybar, fuzzel, dunst, btop, lazygit, fzf, yazi, GTK3) lấy màu qua
`scripts/themes.lua`: sinh file màu của theme đang dùng. File sinh ra có dòng "đừng sửa tay".

Đổi theme / độ đục **không sửa file nào trong repo** (không có git diff):

- lựa chọn hiện tại là state của máy, ngoài repo: `~/.local/state/dotfiles/theme` (tên theme base46),
  `~/.local/state/dotfiles/opacity` (1.0 = đục), cạnh `mode`. nvim đọc qua `nvim/lua/theme/state.lua`, tmux đọc thẳng.
- file màu sinh thẳng vào `~/.config/<app>/` (file thường, không phải symlink): `alacritty/theme.toml`, `ghostty/theme`,
  `tmux/theme.conf`, `sway/theme.conf`, `waybar/theme.css`, `fuzzel/theme.ini`, `gtk-3.0/theme.css`,
  `btop/themes/dotfiles.theme`, `dunst/dunstrc.d/colors.conf`, `swaylock/config`, `fzf/fzfrc`, `yazi/theme.toml`,
  `yazi/plugins/palette.yazi/main.lua`, `lazygit/theme.yml`; độ đục: `ghostty/opacity`, `alacritty/opacity.toml`,
  `waybar/opacity.css`. Config trong repo chỉ include các đường dẫn cố định này.
- lazygit nạp `theme.yml` qua `LG_CONFIG_FILE` (`sway/env.sh`).

Giao diện chung = giao diện NvChad (góc vuông, separator "block"), mỗi app tô đúng group NvChad tương ứng
(ghi trong comment template của `scripts/themes.lua`):

- thanh trạng thái = statusline "default": khối mode `St_*Mode` + khe grey, ô chữ `lightbg`, thông tin chữ trên nền
  `statusline_bg`, cuối thanh cặp ô [icon nền red][chữ] (cwd) và [icon nền green][chữ] (vị trí). Waybar (đáy màn
  hình: logo = khối mode, ô cửa sổ, ô ngày, ô giờ), status của yazi (mode, file, cwd, `12/40`), đuôi phải của tmux.
- dải tab = tabufline: nền `black2`, tab hiện tại nền editor chữ white, tab khác chữ `light_grey`, nút cuối
  `one_bg3` / red. Thanh tmux (ở trên; tab = window, 󰅖 đỏ bấm để đóng), workspace waybar, header yazi, tiêu đề cửa
  sổ sway (tabbed/stacked).
- picker / popup / thông báo = telescope "borderless": khối `darker_black` không viền, tiêu đề chip chữ black trên
  red, mục chọn `black2`, ký tự khớp blue: fuzzel, popup tmux (lazygit, terminal), dunst (chip tên app theo mức),
  fzf. Menu tmux = Pmenu (mục chọn `pmenu_bg`).
- viền focus = FloatBorder (blue): cửa sổ sway, pane tmux, khung lazygit; vạch ngăn = WinSeparator (`line`).
- sway luôn có gaps 8 để lộ ảnh nền; nền trong suốt (`$mod+o`) = glassy của base46: nvim, ghostty, nền thanh tmux
  (`@transparent`) và waybar.

```sh
scripts/theme.sh [<tên>|next|prev|random]   # đổi theme cho mọi app, kể cả nvim đang mở (= <leader>th trong nvim, $mod+Shift+t)
scripts/link-dotfiles.sh [<tên>]  # link + sinh lại file màu / độ đục (máy mới, hoặc sau khi sửa template)
nvim -l scripts/themes.lua        # chỉ sinh lại file màu của theme đang dùng (sau khi update base46 / sửa template)
nvim -l scripts/themes.lua --list # mọi theme có thể dùng
scripts/opacity.sh               # bật/tắt nền trong suốt (sway $mod+o; nvim dùng transparency của base46)
```

## Kiểm tra

```sh
scripts/check.sh   # nvim load không lỗi (headless) · stylua · shellcheck · shfmt · cú pháp shell · sway -C
```

Chạy sau khi sửa config hoặc update nvim. stylua/shellcheck/shfmt lấy từ PATH, không có thì dùng bản Mason cài.

Quy ước format (`.editorconfig`, `stylua.toml`): Lua và shell thụt bằng tab, dòng Lua tối đa 140 cột; JSON/YAML/TOML 2 dấu cách.
Format lại: `stylua .` và `shfmt -w bin/* sway/*.sh scripts/*.sh`.
