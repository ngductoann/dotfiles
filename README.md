# dotfiles

Config Neovim, terminal (Ghostty), tmux và desktop sway (waybar, fuzzel, dunst), đặt trong `~/.config/dotfiles`.
Chạy trên Debian 13 (trixie) và Fedora (>= 45; bản [Sway Spin](https://fedoraproject.org/spins/sway/) hay bản khác đều được).

```
nvim/          => ~/.config/nvim (symlink cả thư mục)
ghostty/       tmux/  yazi/  btop/  lazygit/  fzf/  dircolors/  fastfetch/
sway/          swaylock/ waybar/  autostart/  fuzzel/  dunst/  gtk-3.0/  fontconfig/
               => ~/.config/<tên>/* (symlink từng file, thêm file mới không cần sửa script)
bin/           dmenu, dmenu_run (gọi fuzzel thay dmenu) => ~/.local/bin
applications/  => ~/.local/share/applications (ẩn .desktop thừa khỏi launcher)
zsh/zshrc      => ~/.zshrc (oh-my-zsh + powerlevel10k + plugin), zsh/p10k.zsh => ~/.p10k.zsh (cả mode server)
zsh/zprofile   => ~/.zprofile (session "Sway" của sddm nạp env/PATH từ sway/env.sh)
scripts/       install-packages.sh · link-dotfiles.sh · theme.sh · themes.lua · check.sh
```

Ghi chú từng app:

- sway: gói do `scripts/install-packages.sh` cài; chọn session "Sway" mặc định ở sddm. sddm chạy
  `/etc/sddm/wayland-session` => zsh đọc `~/.zprofile` => nạp `sway/env.sh` (PATH, nvm, go, biến Wayland, fcitx5).
  `sway/system.sh`: âm lượng, độ sáng, chụp màn hình (grim/slurp). `sway/power.sh`: menu nguồn ($mod+Shift+e).
  `sway/lock.sh`: màn hình khoá = swaylock trên ảnh nền làm mờ (ImageMagick, cache ở `~/.cache/sway/lock.png`), vòng tròn theo palette (`~/.config/swaylock/config`, sinh ngoài repo).
  `autostart/` tắt nm-applet bản thường và xwaylandvideobridge.
  Không include `/etc/sway/config.d/*` (Debian để `50-systemd-user.conf`, Fedora Sway Spin để bar/phím của
  `sway-config-fedora`, dễ đè config này) => `sway/config` tự đẩy `WAYLAND_DISPLAY`/`SWAYSOCK` vào systemd/D-Bus.
  App Electron cần `--enable-wayland-ime` (hoặc chạy qua XWayland) để gõ tiếng Việt bằng fcitx5.
- font (install-packages.sh cài vào `~/.local/share/fonts`, luôn theo release mới nhất): terminal + sway/waybar/fuzzel/dunst
  = Maple Mono NF (release của subframe7536/maple-font), fontconfig: sans = UbuntuSans, monospace = UbuntuMono (Nerd Font). Thêm Nerd Font Cascadia, Iosevka (dùng tuỳ ý).
- zsh: oh-my-zsh, theme powerlevel10k (`p10k configure` làm lại prompt rồi chép `~/.p10k.zsh` vào `zsh/p10k.zsh` nếu
  link bị thay bằng file), plugin git, zsh-autosuggestions, fast-syntax-highlighting.
- btop: `btop.conf` do btop tự ghi (ngoài repo), chỉ `color_theme` được đặt (`dotfiles`).
- fzf: cần `export FZF_DEFAULT_OPTS_FILE=~/.config/fzf/fzfrc` (đã có trong `sway/env.sh`; shell cũng phải có).
- dircolors: `eval "$(dircolors -b ~/.config/dircolors/dircolors)"` trong `~/.zshrc`.
- yazi: `y` trong `~/.zshrc` (thoát yazi thì cd theo).

## Cài đặt

```sh
git clone https://github.com/ngductoann/dotfiles.git ~/.config/dotfiles
~/.config/dotfiles/scripts/install-packages.sh       # gói, zsh + oh-my-zsh, tool dev, nvim, font, sddm… · -n: chỉ in
~/.config/dotfiles/scripts/link-dotfiles.sh          # PC (mặc định): link mọi config · -n: chỉ in, không đổi gì
~/.config/dotfiles/scripts/link-dotfiles.sh -s       # server: chỉ nvim, tmux, yazi, zsh (install-packages.sh -s: bỏ phần desktop)
```

Mode (`-s` / `-p`) được nhớ ở `~/.local/state/dotfiles/mode`, dùng chung cho cả hai script, lần chạy sau không cần ghi lại.

File cũ khác nội dung được backup thành `*.bak.<timestamp>`.

`install-packages.sh` chạy lại bao nhiêu lần cũng được (có rồi thì bỏ qua). Tự nhận distro qua `/etc/os-release`;
danh sách gói (mỗi distro một bộ, cùng nhóm theo app) nằm trong script. Cài ở cả hai mode:

- zsh làm login shell (sddm cũng nạp env của phiên sway qua `~/.zprofile`), oh-my-zsh + powerlevel10k + plugin clone
  vào `~/.oh-my-zsh` (không chạy install.sh của oh-my-zsh, `~/.zshrc` lấy từ repo).
- Tool dev: C/C++ (gcc, g++, make, cmake, ninja, clang, llvm, lldb, gdb, clang-format/tidy, valgrind), OpenJDK 21 + 25
  (mặc định 25), Maven, Docker Engine (repo chính thức của Docker: docker-ce, buildx, compose plugin; bật service, thêm
  user vào group `docker`), Gradle (bản mới nhất vào `/opt`, link `/usr/local/bin/gradle`: apt chỉ có 4.4, Fedora
  không có), Rust (rustup, `~/.cargo`), nvm (`~/.nvm`) + Node LTS.

- Debian: ngoài apt, yazi lấy từ repo apt của yazi; Go là bản release chính thức (`/usr/local/go`); ghostty là gói .deb cho trixie của
  [mkasberg/ghostty-ubuntu](https://github.com/mkasberg/ghostty-ubuntu) (không tự cập nhật); Neovim là bản release
  chính thức (`/opt`, chỉ khi `nvim` < 0.12); tree-sitter CLI là binary release chính thức (`~/.local/bin`, chỉ khi
  `tree-sitter` < 0.26: nvim-treesitter cần để build parser).
- Fedora: dùng gói của repo Fedora, kể cả neovim, tree-sitter-cli, golang, rustup. Chỉ yazi và ghostty lấy từ COPR
  (`lihaohong/yazi`, `scottames/ghostty`) khi repo chưa có. Không có autotiling (sway tách cửa sổ
  kiểu mặc định), polkit agent là `lxqt-policykit`. Không cài TLP: dùng `tuned` / `tuned-ppd` có sẵn của Fedora.
- Display manager: máy đã bật DM khác (gdm, lightdm…) thì giữ nguyên, chỉ cài sddm khi chưa có DM nào (Fedora: greeter
  chạy trên sway, `sddm-wayland-sway`; Sway Spin có sẵn sddm).

## Neovim

Ít config, ít plugin (`vim.pack`, nvim >= 0.12), phần còn lại là API có sẵn của nvim:

- plugin: mini.nvim (base16, pick, extra, files, clue, pairs, surround, ai, bufremove, comment, notify,
  statusline, starter), nvim-treesitter, blink.cmp, gitsigns, conform, mason + nvim-lspconfig.
- LSP: mason chỉ tải binary (`:MasonInstallAll` cài đủ danh sách ở `nvim/lua/config/tools.lua`), nvim-lspconfig cấp
  cấu hình (override ở `nvim/after/lsp/`), native `vim.lsp` bật server / keymap (mặc định `grn` `gra` `grr` `gri` `K`
  + `gd`) / diagnostic.
- tự viết bằng API: đi giữa split nvim ↔ pane tmux bằng `<C-h/j/k/l>`
  (`config/keymaps.lua` + `tmux/tmux.conf`, không cần vim-tmux-navigator).

## Màu

Một scheme base16 / base24 của [tinted-theming/schemes](https://github.com/tinted-theming/schemes). Scheme đang dùng
lưu ở `~/.local/state/dotfiles/scheme` (ngoài repo => đổi theme không tạo git diff); chưa có file thì dùng `DEFAULT`
trong `nvim/lua/theme/scheme.lua` (`base24/one-black`). Repo schemes do `vim.pack` tải (`load = false`,
khoá commit trong `nvim-pack-lock.json`, cập nhật bằng `vim.pack.update()`).

- nvim: không dùng colorscheme / plugin màu; `nvim/lua/theme/groups/` (`editor` · `syntax` · `lsp` · `plugins`) tô
  mọi group (giao diện, syntax, treesitter, LSP, diagnostic, mini.*, blink, gitsigns) bằng `nvim_set_hl` theo base16 styling.
- sway, swaylock, waybar, fuzzel, dunst, btop, lazygit, fzf, yazi, GTK3, tmux, ghostty:
  `nvim -l scripts/themes.lua` sinh file màu thẳng vào `~/.config/<app>/` (file thường, ngoài repo;
  `scripts/link-dotfiles.sh` tự chạy). Config trong repo include đường dẫn cố định (`tmux/theme.conf`,
  `ghostty/theme`…). lazygit nạp `theme.yml` qua `LG_CONFIG_FILE` (`sway/env.sh`).
- Đổi scheme: `$mod+Shift+t` / `scripts/theme.sh` (chọn bằng fuzzel / fzf), `scripts/theme.sh <tên>` (`chalk` hoặc `base16/nord`),
  `next` · `prev` · `random` · `list` · `current`. Script ghi file state, chạy `scripts/themes.lua` rồi nạp lại app
  đang chạy: nvim (mọi instance), tmux, sway + waybar, dunst, ghostty, btop (`SIGUSR2`), lazygit (tự nạp lại config
  khi được focus; pane tmux chạy lazygit được gửi focus-in). yazi dùng chỉ số màu terminal (ghostty đặt
  thêm ô 16–21 = `base09 0F 01 02 04 06`) nên đổi theo terminal ngay. Chỉ app GTK phải mở lại.
- Giao diện chung theo thanh tmux: thanh nền `base00` (như nền terminal) chữ `base04`, chỉ khối cần nổi mới có nền riêng, mục đang chọn `base02` chữ `base07`,
  khối giờ `base00` trên `base04`; popup (fuzzel, dunst, tooltip) nền `base00` viền `base03` 1px; viền focus `base0D`.
  Màu ANSI của terminal theo cách tinted-theming gán (0–7: `base00 08 0B 0A 0D 0E 0C 05`, 8: `base03`, 15: `base07`;
  9–14 sáng = `base12`–`base17` nếu là base24, không thì lặp lại màu thường).
  Waybar (đáy): workspace · mode · tiêu đề cửa sổ | tray · âm lượng · mạng · pin · giờ. yazi: thanh dưới như statusline nvim (mode · base02 · base00), tab như cửa sổ tmux.

## tmux

Không plugin: prefix `C-a`, split `|` `-`, popup lazygit (`g`) / terminal (`t`), chọn session (`o`), copy mode vi
(`v`, `y` copy qua OSC52), màu ở `~/.config/tmux/theme.conf` (sinh ra).

## Kiểm tra

```sh
scripts/check.sh   # nvim load không lỗi (headless) · stylua · shellcheck · shfmt · cú pháp shell · sway -C
```

Chạy sau khi sửa config hoặc update nvim. stylua/shellcheck/shfmt lấy từ PATH, không có thì dùng bản Mason cài.

Quy ước format (`.editorconfig`, `stylua.toml`): Lua và shell thụt bằng tab, dòng Lua tối đa 140 cột; JSON/YAML/TOML 2 dấu cách.
Format lại: `stylua .` và `shfmt -w bin/* sway/*.sh scripts/*.sh`.
