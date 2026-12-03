-- Sinh file màu cho rice (sway, swaylock, waybar, fuzzel, gtk, dunst, btop, lazygit, fzf, yazi, tmux, ghostty,
-- alacritty) từ scheme tinted-theming đang chọn ở nvim/lua/theme (theme.scheme). Ghi thẳng vào ~/.config/<app>/
-- (file thường, KHÔNG nằm trong repo); config trong repo include đường dẫn cố định:
--   sway/theme.conf · waybar/theme.css · fuzzel/theme.ini · gtk-3.0/theme.css · btop/themes/dotfiles.theme
--   dunst/dunstrc.d/colors.conf · swaylock/config · fzf/fzfrc · yazi/theme.toml · lazygit/theme.yml
--   tmux/theme.conf · ghostty/theme · alacritty/theme.toml
-- Mode server (~/.local/state/dotfiles/mode) => chỉ yazi + tmux.
-- Dùng: nvim -l scripts/themes.lua     (sau khi sửa template; đổi scheme + nạp lại app: scripts/theme.sh)
--
-- Màu = ô base16 (base00…base0F) của scheme, vai trò như nvim tô (nvim/lua/theme); ${ansiN} = màu ANSI N (theme.ansi()).
-- Chữ trên nền: ${X_on_Y} = ô X dùng làm chữ trên nền Y. Như lưới an toàn của nvim (theme/audit.lua fix()): X sát Y
-- (dưới ngưỡng audit.MIN.fg) thì đẩy ra xa vừa đủ, không thì giữ nguyên X => scheme nào chữ cũng không chìm vào nền.
-- Chữ nào nằm trên nền nào thì ghi rõ bằng ${X_on_Y}, ${X} trần chỉ cho nền, viền, thanh đồ thị.
-- Kiểm tra mọi scheme: nvim -l scripts/themes.lua --check (scripts/check.sh gọi).
-- Terminal (ghostty, alacritty) đặt thêm ô 16–21 = base09 0F 01 02 04 06 như template terminal của tinted-theming =>
-- mọi ô base16 đều có một chỉ số màu (INDEX). yazi dùng chỉ số đó thay hex => đổi màu ngay theo terminal (yazi không
-- tự nạp lại theme.toml); riêng mode server (terminal là máy khác, chưa chắc có ô 16–21) yazi vẫn dùng hex.
-- Quy ước chung (giống tmux): thanh nền base00 (như nền terminal / buffer) chữ base04, mục đang chọn base02 chữ base07 đậm, khối giờ base00 trên
-- base04; popup nền base00 viền base03; viền focus / nhấn base0D; ký tự khớp / tìm kiếm base0A (Search); lỗi base08,
-- cảnh báo base0E.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(arg[0])))
vim.opt.rtp:prepend(root .. "/nvim")
local theme = require("theme")

local function read(path)
	local f = assert(io.open(path))
	local s = f:read("a")
	f:close()
	return s
end
local function write(path, s)
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	local f = assert(io.open(path, "w"))
	f:write(s)
	f:close()
end
-- ${màu}: tên màu trong palette, ${màu_hex}: không có dấu # (thiếu tên => lỗi)
local function fill(template, c)
	return (template:gsub("%${([%w_]+)}", function(key) return c[key] end))
end

local header = ("# Sinh bởi scripts/themes.lua (scheme %s) đừng sửa tay, sửa template / nvim/lua/theme rồi chạy lại.\n"):format(
	theme.scheme
)

-- sway: tiêu đề cửa sổ (tabbed/stacked, floating) như tab tmux; viền focus base0D như pane tmux
local sway = [==[
# class                 border        bg            text          indicator     child_border
client.focused          ${base02} ${base02} ${base07_on_base02} ${base0D} ${base0D}
client.focused_inactive ${base00} ${base00} ${base05_on_base00} ${base02} ${base02}
client.unfocused        ${base00} ${base00} ${base04_on_base00} ${base02} ${base02}
client.urgent           ${base09} ${base09} ${base00_on_base09} ${base09} ${base09}
client.placeholder      ${base00} ${base00} ${base04_on_base00} ${base00} ${base00}
client.background       ${base00}

# Nền desktop khi không có ảnh nền (ảnh nền ở sway/config đè lên nếu có)
output * bg ${base00} solid_color
]==]

-- swaylock: không có include => sinh thẳng ~/.config/swaylock/config. Ảnh nền mờ do sway/lock.sh thêm.
-- Màu RRGGBB[AA], không có #.
local swaylock = [==[
ignore-empty-password
show-failed-attempts
indicator-caps-lock
indicator-idle-visible
indicator-radius=110
indicator-thickness=8
font=Maple Mono NF
font-size=18
color=${base00_hex}
scaling=fill
line-uses-inside
separator-color=00000000
key-hl-color=${base0D_hex}
bs-hl-color=${base08_hex}
caps-lock-key-hl-color=${base0A_hex}
caps-lock-bs-hl-color=${base08_hex}
inside-color=${base00_hex}d9
inside-clear-color=${base00_hex}d9
inside-caps-lock-color=${base00_hex}d9
inside-ver-color=${base00_hex}d9
inside-wrong-color=${base00_hex}d9
ring-color=${base04_hex}
ring-clear-color=${base08_hex}
ring-caps-lock-color=${base0A_hex}
ring-ver-color=${base0D_hex}
ring-wrong-color=${base08_hex}
text-color=${base05_on_base00_hex}
text-clear-color=${base08_on_base00_hex}
text-caps-lock-color=${base0A_on_base00_hex}
text-ver-color=${base0D_on_base00_hex}
text-wrong-color=${base08_on_base00_hex}
layout-bg-color=00000000
layout-border-color=00000000
layout-text-color=${base04_on_base00_hex}
]==]

-- waybar: chỉ @define-color, rule ở waybar/style.css (@import file này). ${on_pairs} = mọi @X_on_Y style.css dùng.
local waybar = [==[
@define-color base00 ${base00};
@define-color base01 ${base01};
@define-color base02 ${base02};
@define-color base03 ${base03};
@define-color base04 ${base04};
@define-color base05 ${base05};
@define-color base06 ${base06};
@define-color base07 ${base07};
@define-color base08 ${base08};
@define-color base09 ${base09};
@define-color base0A ${base0A};
@define-color base0B ${base0B};
@define-color base0C ${base0C};
@define-color base0D ${base0D};
@define-color base0E ${base0E};
@define-color base0F ${base0F};
${on_pairs}]==]

-- fuzzel: chỉ màu (RRGGBBAA), bố cục ở fuzzel/fuzzel.ini. Như popup tmux: nền base00 viền base03
local fuzzel = [==[
[colors]
background=${base00_hex}ff
text=${base05_on_base00_hex}ff
prompt=${base04_on_base00_hex}ff
placeholder=${base03_on_base00_hex}ff
input=${base07_on_base00_hex}ff
match=${base0A_on_base00_hex}ff
selection=${base02_hex}ff
selection-text=${base07_on_base02_hex}ff
selection-match=${base0A_on_base02_hex}ff
counter=${base03_on_base00_hex}ff
border=${base03_hex}ff
]==]

-- dunst: chỉ màu, bố cục + format ở dunst/dunstrc. Dunst không có include => drop-in dunstrc.d/ đè lên dunstrc.
-- Như popup tmux: nền base00 viền base03; khẩn = viền base08. Thanh tiến trình OSD = base0D.
local dunst = [==[
[global]
background = "${base00}"
foreground = "${base05_on_base00}"
frame_color = "${base03}"
highlight = "${base0D}"

[urgency_low]
foreground = "${base04_on_base00}"

[urgency_critical]
frame_color = "${base08}"
highlight = "${base08}"
]==]

-- btop: ~/.config/btop/themes/dotfiles.theme, btop.conf (btop tự ghi, ngoài repo) trỏ color_theme = "dotfiles"
local btop = [==[
theme[main_bg]="${base00}"
theme[main_fg]="${base05_on_base00}"
theme[title]="${base07_on_base00}"
theme[hi_fg]="${base0A_on_base00}"
theme[selected_bg]="${base02}"
theme[selected_fg]="${base07_on_base02}"
theme[inactive_fg]="${base03_on_base00}"
theme[graph_text]="${base04_on_base00}"
theme[meter_bg]="${base02}"
theme[proc_misc]="${base0C_on_base00}"
theme[cpu_box]="${base03}"
theme[mem_box]="${base03}"
theme[net_box]="${base03}"
theme[proc_box]="${base03}"
theme[div_line]="${base02}"
theme[temp_start]="${base0B}"
theme[temp_mid]="${base0A}"
theme[temp_end]="${base08}"
theme[cpu_start]="${base0B}"
theme[cpu_mid]="${base0A}"
theme[cpu_end]="${base08}"
theme[free_start]="${base0B}"
theme[free_mid]="${base0B}"
theme[free_end]="${base0C}"
theme[cached_start]="${base0D}"
theme[cached_mid]="${base0D}"
theme[cached_end]="${base0C}"
theme[available_start]="${base0C}"
theme[available_mid]="${base0C}"
theme[available_end]="${base0B}"
theme[used_start]="${base0A}"
theme[used_mid]="${base09}"
theme[used_end]="${base08}"
theme[download_start]="${base0D}"
theme[download_mid]="${base0D}"
theme[download_end]="${base0E}"
theme[upload_start]="${base0B}"
theme[upload_mid]="${base0B}"
theme[upload_end]="${base0A}"
theme[process_start]="${base0B}"
theme[process_mid]="${base0A}"
theme[process_end]="${base08}"
]==]

-- lazygit: ~/.config/lazygit/theme.yml, nạp sau config.yml qua LG_CONFIG_FILE (sway/env.sh) => đè khoá gui.theme.
local lazygit = [==[
gui:
  theme:
    activeBorderColor: ["${base0D}", bold]
    inactiveBorderColor: ["${base02}"]
    searchingActiveBorderColor: ["${base0A_on_base00}", bold]
    optionsTextColor: ["${base0D_on_base00}"]
    selectedLineBgColor: ["${base02}"]
    inactiveViewSelectedLineBgColor: ["${base01}"]
    cherryPickedCommitFgColor: ["${base0D_on_base02}"]
    cherryPickedCommitBgColor: ["${base02}"]
    markedBaseCommitFgColor: ["${base0D_on_base02}"]
    markedBaseCommitBgColor: ["${base02}"]
    unstagedChangesColor: ["${base08_on_base00}"]
    defaultFgColor: ["${base05_on_base00}"]
]==]

-- fzf: ~/.config/fzf/fzfrc, nạp qua FZF_DEFAULT_OPTS_FILE (fzf >= 0.47)
local fzf = [==[
--color=fg:${base05_on_base00},bg:-1,fg+:${base07_on_base02},bg+:${base02},gutter:-1
--color=hl:${base0A_on_base00}:bold,hl+:${base0A_on_base02}:bold,query:${base07_on_base00}
--color=info:${base03_on_base00},prompt:${base04_on_base00},pointer:${base0D_on_base02},marker:${base0B_on_base00}
--color=spinner:${base0A_on_base00},header:${base03_on_base00},label:${base04_on_base00}
--color=border:${base03},separator:${base02},scrollbar:${base02},preview-border:${base03}
]==]

-- yazi: kiểu chung của rice, đè lên theme mặc định (phần không ghi giữ nguyên). ${baseXX} = chỉ số màu terminal (INDEX).
--   statusline = statusline nvim, 3 lớp: ngoài màu mode (normal base04 · select base0B như Visual · unset base0E
--   như Replace) · giữa base02 · trong nền base00 · tab = cửa sổ tmux (active base02 + base07 đậm)
--   dòng con trỏ base02 + base07 đậm · popup (which, input, confirm, help…) viền base03, tiêu đề base0D
--   marker: copy base0B, cut base08, mark base0C, chọn base0A · tìm kiếm base0A (Search)
-- Màu tên file: thư mục base0D (Directory), chạy được base0B, ảnh base0A, media base0E, nén base08, tài liệu base0C.
local yazi = [==[
#:schema https://yazi-rs.github.io/schemas/theme.json

[mgr]
cwd = { fg = "${base0D_on_base00}", bold = true }

find_keyword  = { fg = "${base0A_on_base00}", bold = true, underline = true }
find_position = { fg = "${base0E_on_base00}", bold = true }
symlink_target = { fg = "${base03_on_base00}", italic = true }

marker_copied   = { fg = "${base0B}", bg = "${base0B}" }
marker_cut      = { fg = "${base08}", bg = "${base08}" }
marker_marked   = { fg = "${base0C}", bg = "${base0C}" }
marker_selected = { fg = "${base0A}", bg = "${base0A}" }
marker_symbol   = "▌"

count_copied   = { fg = "${base00_on_base0B}", bg = "${base0B}", bold = true }
count_cut      = { fg = "${base00_on_base08}", bg = "${base08}", bold = true }
count_selected = { fg = "${base00_on_base0A}", bg = "${base0A}", bold = true }

border_symbol = "│"
border_style  = { fg = "${base02}" }

[tabs]
active    = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }
inactive  = { fg = "${base04_on_base00}", bg = "${base00}" }
sep_inner = { open = " ", close = " " }
sep_outer = { open = "", close = "" }

[mode]
normal_main = { fg = "${base00_on_base04}", bg = "${base04}", bold = true }
normal_alt  = { fg = "${base06_on_base02}", bg = "${base02}" }
select_main = { fg = "${base00_on_base0B}", bg = "${base0B}", bold = true }
select_alt  = { fg = "${base06_on_base02}", bg = "${base02}" }
unset_main  = { fg = "${base00_on_base0E}", bg = "${base0E}", bold = true }
unset_alt   = { fg = "${base06_on_base02}", bg = "${base02}" }

[indicator]
parent  = { fg = "${base07_on_base01}", bg = "${base01}" }
current = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }
preview = { bg = "${base01}" }
padding = { open = "", close = "" }

[status]
overall    = { fg = "${base04_on_base00}", bg = "${base00}" }
sep_left   = { open = "", close = "" }
sep_right  = { open = "", close = "" }
perm_sep   = { fg = "${base03_on_base00}" }
perm_type  = { fg = "${base0D_on_base00}" }
perm_read  = { fg = "${base0A_on_base00}" }
perm_write = { fg = "${base08_on_base00}" }
perm_exec  = { fg = "${base0B_on_base00}" }
progress_label  = { fg = "${base07_on_base02}", bold = true }
progress_normal = { fg = "${base0D_on_base02}", bg = "${base02}" }
progress_error  = { fg = "${base08_on_base02}", bg = "${base02}" }

[which]
border          = { fg = "${base03}" }
mask            = { bg = "${base00}" }
cand            = { fg = "${base0D_on_base00}", bold = true }
rest            = { fg = "${base03_on_base00}" }
desc            = { fg = "${base05_on_base00}" }
separator       = "  "
separator_style = { fg = "${base02}" }

[confirm]
border  = { fg = "${base03}" }
title   = { fg = "${base0D_on_base00}", bold = true }
btn_yes = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }
btn_no  = { fg = "${base04_on_base00}" }

[spot]
border   = { fg = "${base03}" }
title    = { fg = "${base0D_on_base00}", bold = true }
tbl_col  = { fg = "${base0D_on_base00}" }
tbl_cell = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }

[notify]
title_info  = { fg = "${base0B_on_base00}", bold = true }
title_warn  = { fg = "${base0E_on_base00}", bold = true }
title_error = { fg = "${base08_on_base00}", bold = true }

[pick]
border   = { fg = "${base03}" }
active   = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }
inactive = { fg = "${base05_on_base00}" }

[input]
border   = { fg = "${base03}" }
title    = { fg = "${base0D_on_base00}", bold = true }
value    = { fg = "${base05_on_base00}" }
selected = { bg = "${base02}" }

[cmp]
border   = { fg = "${base03}" }
active   = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }
inactive = { fg = "${base05_on_base00}" }

[tasks]
border  = { fg = "${base03}" }
title   = { fg = "${base0D_on_base00}", bold = true }
hovered = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }

[help]
border  = { fg = "${base03}" }
chord   = { fg = "${base0D_on_base00}", bold = true }
action  = { fg = "${base05_on_base00}" }
hovered = { fg = "${base07_on_base02}", bg = "${base02}", bold = true }

[filetype]
rules = [
	{ mime = "**/image/*", fg = "${base0A_on_base00}" },
	{ mime = "**/{audio,video}/*", fg = "${base0E_on_base00}" },
	{ mime = "**/application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}", fg = "${base08_on_base00}" },
	{ mime = "**/application/{pdf,doc,rtf}", fg = "${base0C_on_base00}" },
	{ mime = "vfs/{absent,stale}", fg = "${base03_on_base00}" },
	{ url = "*", is = "orphan", fg = "${base08_on_base00}", italic = true, crossed = true },
	{ url = "*", is = "dummy", fg = "${base08_on_base00}", italic = true },
	{ url = "*/", is = "dummy", fg = "${base08_on_base00}", italic = true },
	{ url = "*", is = "link", fg = "${base0C_on_base00}" },
	{ url = "*", is = "exec", fg = "${base0B_on_base00}" },
	{ url = "*/", fg = "${base0D_on_base00}", bold = true },
	{ url = "*", fg = "${base05_on_base00}" },
]
]==]

-- GTK3 (Thunar…): chỉ @define-color, rule ở gtk-3.0/gtk.css (@import file này). Tên t_* để khỏi đụng màu của Adwaita.
local gtk = [==[
@define-color t_bg ${base00};
@define-color t_float ${base01};
@define-color t_raised ${base02};
@define-color t_line ${base02};
@define-color t_sel_bg ${base02};
@define-color t_sel_fg ${base07_on_base02};
@define-color t_selection ${base02};
@define-color t_fg ${base05_on_base00};
@define-color t_float_fg ${base05_on_base01};
@define-color t_raised_fg ${base05_on_base02};
@define-color t_muted ${base04_on_base00};
@define-color t_faint ${base03_on_base00};
@define-color t_faint_float ${base03_on_base01};
@define-color t_accent ${base0D};
@define-color t_on_accent ${base00_on_base0D};
@define-color t_border ${base02};
@define-color t_focus ${base0D};
@define-color t_error ${base08};
@define-color t_on_error ${base00_on_base08};
@define-color t_warn ${base0A};
@define-color t_on_warn ${base00_on_base0A};
]==]

-- tmux: ~/.config/tmux/theme.conf, tmux.conf source-file ở phần giao diện (bố cục ở tmux.conf, ở đây chỉ dòng có màu)
--  [ session ] 1 zsh  2 nvim  3 btop                                  host  14:32
--  session: base04, prefix base0B, copy-mode base09 · cửa sổ active base02 + base07 đậm · giờ base00 trên base04
local tmux = [==[
set -g status-style "bg=${base00},fg=${base04_on_base00}"
set -g status-left "#[fg=#{?client_prefix,${base00_on_base0B},#{?pane_in_mode,${base00_on_base09},${base00_on_base04}}},bg=#{?client_prefix,${base0B},#{?pane_in_mode,${base09},${base04}}},bold] #S #[default] "
set -g status-right "#[fg=${base04_on_base00}] #h #[fg=${base00_on_base04},bg=${base04},bold] %H:%M "
setw -g window-status-current-format "#[fg=${base07_on_base02},bg=${base02},bold] #I #W#{?window_zoomed_flag, +,} "
setw -g window-status-activity-style "fg=${base09_on_base00}"

set -g pane-border-style        "fg=${base02}"
set -g pane-active-border-style "fg=${base0D}"
set -g message-style            "bg=${base01},fg=${base05_on_base01}"
set -g mode-style               "bg=${base02},fg=${base05_on_base02}"
set -g popup-border-style       "fg=${base03}"
set -g display-panes-active-colour "${base0A}"
set -g display-panes-colour        "${base03}"
setw -g clock-mode-colour          "${base0A_on_base00}"
]==]

-- ghostty: ~/.config/ghostty/theme (config-file ở cuối ghostty/config). Tìm kiếm như Search / IncSearch của nvim.
local ghostty = [==[
background = ${base00}
foreground = ${base05}
cursor-color = ${base05}
cursor-text = ${base00}
selection-background = ${base02}
selection-foreground = cell-foreground
search-foreground = ${base01_on_base0A}
search-background = ${base0A}
search-selected-foreground = ${base01_on_base09}
search-selected-background = ${base09}
palette = 0=${ansi0}
palette = 1=${ansi1}
palette = 2=${ansi2}
palette = 3=${ansi3}
palette = 4=${ansi4}
palette = 5=${ansi5}
palette = 6=${ansi6}
palette = 7=${ansi7}
palette = 8=${ansi8}
palette = 9=${ansi9}
palette = 10=${ansi10}
palette = 11=${ansi11}
palette = 12=${ansi12}
palette = 13=${ansi13}
palette = 14=${ansi14}
palette = 15=${ansi15}
palette = 16=${base09}
palette = 17=${base0F}
palette = 18=${base01}
palette = 19=${base02}
palette = 20=${base04}
palette = 21=${base06}
]==]

-- alacritty: ~/.config/alacritty/theme.toml (general.import trong alacritty.toml)
local alacritty = [==[
[colors.primary]
background = "${base00}"
foreground = "${base05}"

[colors.cursor]
text = "${base00}"
cursor = "${base05}"

[colors.selection]
text = "CellForeground"
background = "${base02}"

[colors.search]
matches = { foreground = "${base01_on_base0A}", background = "${base0A}" }
focused_match = { foreground = "${base01_on_base09}", background = "${base09}" }

[colors.normal]
black   = "${ansi0}"
red     = "${ansi1}"
green   = "${ansi2}"
yellow  = "${ansi3}"
blue    = "${ansi4}"
magenta = "${ansi5}"
cyan    = "${ansi6}"
white   = "${ansi7}"

[colors.bright]
black   = "${ansi8}"
red     = "${ansi9}"
green   = "${ansi10}"
yellow  = "${ansi11}"
blue    = "${ansi12}"
magenta = "${ansi13}"
cyan    = "${ansi14}"
white   = "${ansi15}"

[[colors.indexed_colors]]
index = 16
color = "${base09}"

[[colors.indexed_colors]]
index = 17
color = "${base0F}"

[[colors.indexed_colors]]
index = 18
color = "${base01}"

[[colors.indexed_colors]]
index = 19
color = "${base02}"

[[colors.indexed_colors]]
index = 20
color = "${base04}"

[[colors.indexed_colors]]
index = 21
color = "${base06}"
]==]

local cfg = vim.env.XDG_CONFIG_HOME or vim.fn.expand("~/.config")
local mode_file = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/dotfiles/mode"
local server = vim.uv.fs_stat(mode_file) and read(mode_file):match("server") ~= nil

-- Ghi file thường ở ~/.config/<path>. Bản cũ là symlink => gỡ link trước, không thì ghi xuyên vào repo.
local function emit(path, s)
	path = cfg .. "/" .. path
	local st = vim.uv.fs_lstat(path)
	if st and st.type == "link" then
		os.remove(path)
	end
	write(path, s)
end

local color, audit, scheme = require("theme.color"), require("theme.audit"), require("theme.scheme")
local MIN = audit.MIN.fg

-- Ô base16 => chỉ số màu terminal: ANSI (theme.ansi()) + ô 16–21 đặt ở ghostty / alacritty
-- stylua: ignore
local INDEX = {
	base00 = 0, base01 = 18, base02 = 19, base03 = 8, base04 = 20, base05 = 7, base06 = 21, base07 = 15,
	base08 = 1, base09 = 16, base0A = 3, base0B = 2, base0C = 6, base0D = 4, base0E = 5, base0F = 17,
}

-- "X_on_Y" => X, Y (không đúng dạng => nil)
local function pair(k) return k:match("^(base%x%x)_on_(base%x%x)$") end

-- ${X_on_Y} (hex): X, sát Y quá thì đẩy ra xa vừa đủ ngưỡng (như audit.fix của nvim)
local function on(p, x, y) return color.contrast(p[x], p[y]) >= MIN and p[x] or color.away(p[x], p[y], MIN) end

local function dist(a, b)
	local d = 0
	for i = 2, 6, 2 do
		d = d + (tonumber(a:sub(i, i + 1), 16) - tonumber(b:sub(i, i + 1), 16)) ^ 2
	end
	return d
end

-- ${X_on_Y} (chỉ số terminal, yazi): màu đã đẩy không có ô riêng => ô base16 gần nó nhất mà đủ tương phản trên Y
-- (không ô nào đủ thì ô tương phản cao nhất). Trả tên ô.
local function on_slot(p, x, y)
	if color.contrast(p[x], p[y]) >= MIN then
		return x
	end
	local want, best, score = on(p, x, y), nil, nil
	for slot in vim.spairs(INDEX) do
		local c = color.contrast(p[slot], p[y])
		local sc = c >= MIN and -dist(p[slot], want) or c - 1e9 -- đủ ngưỡng luôn hơn không đủ
		if not score or sc > score then
			best, score = slot, sc
		end
	end
	return best
end

-- Palette để điền template: ô base16/24 + ansi0–15
local function palette(s)
	local p = vim.deepcopy(s.palette)
	for i, v in ipairs(scheme.ansi(s.palette)) do
		p["ansi" .. (i - 1)] = v
	end
	return p
end

-- ${tên} => hex (#rrggbb), ${tên_hex} => không có #; tên = ô, ansiN hoặc X_on_Y
local function vars(p)
	return setmetatable({}, {
		__index = function(_, k)
			local name = k:match("^(.+)_hex$") or k
			local x, y = pair(name)
			local v = x and p[x] and p[y] and on(p, x, y) or p[name]
			if not v then
				error("palette thiếu màu " .. k, 0)
			end
			return name ~= k and v:sub(2) or v
		end,
	})
end
-- ${tên} => chỉ số màu terminal
local function index_vars(p)
	return setmetatable({}, {
		__index = function(_, k)
			local x, y = pair(k)
			local slot = x and INDEX[x] and INDEX[y] and on_slot(p, x, y) or k
			return INDEX[slot] and tostring(INDEX[slot]) or error("không có chỉ số màu cho " .. k, 0)
		end,
	})
end

-- waybar: mỗi @X_on_Y style.css dùng => một dòng @define-color
local on_pairs, seen = {}, {}
for name in read(root .. "/waybar/style.css"):gmatch("@(base%x%x_on_base%x%x)") do
	if not seen[name] then
		seen[name] = true
		on_pairs[#on_pairs + 1] = ("@define-color %s ${%s};\n"):format(name, name)
	end
end
table.sort(on_pairs)
waybar = waybar:gsub("%${on_pairs}", function() return table.concat(on_pairs) end)

-- stylua: ignore
local TEMPLATES = {
	sway = sway, swaylock = swaylock, waybar = waybar, fuzzel = fuzzel, dunst = dunst, btop = btop, lazygit = lazygit,
	fzf = fzf, yazi = yazi, gtk = gtk, tmux = tmux, ghostty = ghostty, alacritty = alacritty,
}

-- Kiểm tra (không ghi file): mọi scheme điền được mọi template, mọi ${X_on_Y} đủ tương phản (cả bản chỉ số của yazi),
-- mọi @tên waybar/style.css · gtk-3.0/gtk.css dùng đều có trong theme.css sinh ra
if arg[1] == "--check" then
	local errs = {}
	for _, css in ipairs({ { "waybar/style.css", waybar }, { "gtk-3.0/gtk.css", gtk } }) do
		local defined = {}
		for name in css[2]:gmatch("@define%-color ([%w_]+)") do
			defined[name] = true
		end
		for name in read(root .. "/" .. css[1]):gsub("/%*.-%*/", ""):gmatch("@([%w_]+)") do
			if name ~= "import" and not defined[name] then
				errs[#errs + 1] = ("%s: @%s không có trong theme.css"):format(css[1], name)
			end
		end
	end
	local pairs_used = {}
	for _, tpl in pairs(TEMPLATES) do
		for k in tpl:gmatch("%${(base%x%x_on_base%x%x)") do
			pairs_used[k] = true
		end
	end
	local n = 0
	for _, id in ipairs(scheme.all()) do
		if not audit.BROKEN[id] then
			n = n + 1
			local p = palette(scheme.read(id))
			local v, iv = vars(p), index_vars(p)
			for name, tpl in vim.spairs(TEMPLATES) do
				local ok, e = pcall(fill, tpl, v)
				if ok and name == "yazi" then
					ok, e = pcall(fill, tpl, iv)
				end
				if not ok then
					errs[#errs + 1] = ("%s %s: %s"):format(id, name, e)
				end
			end
			for k in vim.spairs(pairs_used) do
				local x, y = pair(k)
				local hex, slot = on(p, x, y), on_slot(p, x, y)
				if color.contrast(hex, p[y]) < MIN then
					errs[#errs + 1] = ("%s %s: %s trên %s (%.2f)"):format(id, k, hex, p[y], color.contrast(hex, p[y]))
				end
				if color.contrast(p[slot], p[y]) < MIN then
					errs[#errs + 1] = ("%s %s (yazi, ô %s): %.2f"):format(id, k, slot, color.contrast(p[slot], p[y]))
				end
			end
		end
	end
	for _, e in ipairs(errs) do
		print(e)
	end
	print(("%s %d scheme, %d cặp chữ/nền"):format(#errs > 0 and "✗" or "✓", n, vim.tbl_count(pairs_used)))
	os.exit(#errs > 0 and 1 or 0)
end

local p = palette(theme.load())
local h = header
local css_h = "/* " .. h:sub(3, -2) .. " */\n"
local function render(name, v) return fill(TEMPLATES[name], v or vars(p)) end

-- { đường dẫn trong ~/.config, nội dung, có ở mode server }
local outputs = {
	{ "yazi/theme.toml", h .. render("yazi", server and vars(p) or index_vars(p)), true },
	{ "sway/theme.conf", h .. render("sway") },
	{ "waybar/theme.css", css_h .. render("waybar") },
	{ "fuzzel/theme.ini", h .. render("fuzzel") },
	{ "gtk-3.0/theme.css", css_h .. render("gtk") },
	{ "dunst/dunstrc.d/colors.conf", h .. render("dunst") },
	{ "fzf/fzfrc", h .. render("fzf") },
	{ "swaylock/config", h .. render("swaylock") },
	{ "lazygit/theme.yml", h .. render("lazygit") },
	{ "tmux/theme.conf", h .. render("tmux"), true },
	{ "ghostty/theme", h .. render("ghostty") },
	{ "alacritty/theme.toml", h .. render("alacritty") },
}
if vim.fn.executable("btop") == 1 then
	outputs[#outputs + 1] = { "btop/themes/dotfiles.theme", h .. render("btop") }
end
for _, o in ipairs(outputs) do
	if o[3] or not server then
		emit(o[1], o[2])
	end
end
-- Bản cũ sinh palette cho yazi/init.lua (đã bỏ)
vim.fn.delete(cfg .. "/yazi/plugins/palette.yazi", "rf")

-- btop.conf do btop tự ghi lại khi thoát => chỉ đặt dòng color_theme (chưa có file thì tạo)
if vim.fn.executable("btop") == 1 then
	local bc = cfg .. "/btop/btop.conf"
	local line = 'color_theme = "dotfiles"'
	local ok, cur = pcall(read, bc)
	if not ok then
		write(bc, line .. "\n")
	elseif not cur:find("\n" .. vim.pesc(line)) and not cur:find("^" .. vim.pesc(line)) then
		local out, m = cur:gsub("\ncolor_theme = [^\n]*", "\n" .. line)
		write(bc, m == 0 and line .. "\n" .. cur or out)
	end
end
print("Đã sinh file màu: " .. theme.scheme)
