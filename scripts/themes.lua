-- Sinh theme cho mọi app từ palette Neovim (nvim/lua/theme/palettes/), một nguồn màu duy nhất:
--   mọi palette: <app>/themes/<tên>.* của alacritty, ghostty, tmux, i3, rofi, polybar, btop, gtk-3.0
--   theme đang dùng: dunst/dunstrc.d/colors.conf · fzf/fzfrc · yazi/theme.toml · khối theme của lazygit/config.yml · color_theme của ~/.config/btop/btop.conf
-- Dùng:
--   nvim -l scripts/themes.lua          sinh lại file cho mọi palette (sau khi sửa palette)
--   nvim -l scripts/themes.lua <tên>    sinh lại + đổi theme cho mọi app
-- Thường gọi qua scripts/link-dotfiles.sh [<tên>]: sinh + link file theme mới + đổi theme trong một lệnh.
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
-- ${màu}: tên màu/vai trò đã giải của palette (thiếu tên => lỗi)
local function fill(template, c)
	return (template:gsub("%${([%w_]+)}", function(key) return c[key] end))
end

local header = "# Sinh từ nvim/lua/theme/palettes/%s.lua bởi scripts/themes.lua: đừng sửa tay, sửa palette rồi chạy lại.\n"

local alacritty = [==[
[colors.primary]
background = "${bg}"
foreground = "${fg}"

[colors.cursor]
text = "${bg}"
cursor = "${fg}"

[colors.selection]
text = "CellForeground"
background = "${bg_selection}"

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

# Tìm kiếm / hint / footer: cùng kiểu với nvim (Search, CurSearch) và tmux-thumbs
[colors.search]
matches = { foreground = "CellForeground", background = "${bg_search_match}" }
focused_match = { foreground = "${fg_emphasis}", background = "${bg_search_current}" }

[colors.hints]
start = { foreground = "${bg}", background = "${yellow}" }
end = { foreground = "${green}", background = "${bg_raised}" }

[colors.footer_bar]
foreground = "${fg}"
background = "${bg_raised}"
]==]

local ghostty = [==[
background = ${bg}
foreground = ${fg}
cursor-color = ${fg}
cursor-text = ${bg}
selection-background = ${bg_selection}
selection-foreground = cell-foreground
search-foreground = cell-foreground
search-background = ${bg_search_match}
search-selected-foreground = ${fg_emphasis}
search-selected-background = ${bg_search_current}
]==]

-- Bố cục status bar giải thích ở tmux/tmux.conf. Kiểu "simple retro" chung với polybar/yazi:
--   khối chính (tab hiện tại) = nền accent · thông tin = NHÃN mờ + giá trị · ngăn bằng │ mờ · không icon.
local tmux = [==[
# Nền "default" = nền terminal (opacity trong alacritty.toml) => trong suốt cùng terminal, khớp nvim transparent
set -g status-style "bg=default,fg=${fg}"
set -g window-style        "bg=default"
set -g window-active-style "bg=default"

# Kiểu retro, giống polybar/yazi:   main   1 nvim   2 zsh*   3 btop      Tue 01.12 14:32      CPU 12% │ MEM 40% │ host
#   #[bg=..]#[fg=..] tách riêng: dấu phẩy trong #[...] nằm trong #{?...} sẽ bị hiểu là dấu phân cách điều kiện

# Trái: khối session. Thường = nền bg_raised · đang nhấn prefix = nền prefix · copy mode = nền mode_visual
set -g @mode-bg "#{?client_prefix,${prefix},#{?pane_in_mode,${mode_visual},${bg_raised}}}"
set -g @mode-fg "#{?#{||:#{client_prefix},#{pane_in_mode}},${bg},${fg}}"
set -g status-left "#[bg=#{E:@mode-bg}]#[fg=#{E:@mode-fg}#,bold] #S #[default] "

# Tab = workspace polybar: hiện tại = khối accent, tab khác = chữ mờ
#   cờ kiểu tmux cổ điển: * có output mới · ! bell · Z zoom
setw -g window-status-separator ""
setw -g window-status-format "\
#{?window_bell_flag,#[fg=${error}],#{?window_activity_flag,#[fg=${fg}],#[fg=${fg_muted}]}} #I #W\
#{?window_zoomed_flag,Z,}#{?window_bell_flag,!,#{?window_activity_flag,#[fg=${accent}]*,}} #[default]"
setw -g window-status-current-format "\
#[bg=${accent},fg=${bg},bold] #I #W#{?window_zoomed_flag, Z,} #[default]"

# Sau tab: SYNC (gõ vào mọi pane!) = khối đặc đỏ
set -g @status-mode "#{?synchronize-panes, #[bg=${error}]#[fg=${bg}#,bold] SYNC #[default],}"

# Giữa: ngày mờ, giờ đậm (= module date của polybar)
set -g @status-centre "#[fg=${fg_muted}]%a %d.%m #[fg=${fg},bold]%H:%M#[default]"

# Phải: CPU 12% │ MEM 40% │ host · quá ngưỡng (@cpu_high_thresh / @ram_high_thresh ở tmux.conf) => số đổi màu error
set -g @cpu_low_fg_color  "#[fg=${fg}]"
set -g @cpu_high_fg_color "#[fg=${error}]"
set -g @ram_low_fg_color  "#[fg=${fg}]"
set -g @ram_high_fg_color "#[fg=${error}]"
#   Cửa sổ hẹp: <100 cột ẩn cpu/mem, <70 cột ẩn host
set -g status-right "\
#{?#{e|<:#{client_width},100},,\
#[fg=${fg_faint}]CPU #{cpu_fg_color}#{cpu_percentage}#[default]#[fg=${fg_faint}] │ \
#[fg=${fg_faint}]MEM #{ram_fg_color}#{ram_percentage}#[default]}\
#{?#{e|<:#{client_width},70},,#{?#{e|<:#{client_width},100},,#[fg=${fg_faint}] │ }#[fg=${fg_muted}]#h} "

# Pane: viền mảnh, pane active viền accent; tiêu đề trên viền kiểu ─[ 1 nvim ]─ (chỉ hiện khi >1 pane)
set  -g pane-border-style        "fg=${bg_raised}"
set  -g pane-active-border-style "fg=${accent}"
set  -g pane-border-format "\
#{?pane_active,#[fg=${accent}#,bold][ #P #{pane_current_command} ],#[fg=${fg_faint}][ #P #{pane_current_command} ]}#[default]"

set  -g message-style            "bg=${bg_raised},fg=${fg}"
set  -g message-command-style    "bg=${bg_raised},fg=${accent}"

# Copy mode: selection = Visual nvim, kết quả tìm = Search/CurSearch nvim
setw -g mode-style                    "bg=${bg_selection},fg=${fg}"
setw -g copy-mode-match-style         "bg=${bg_search_match},fg=${fg}"
setw -g copy-mode-current-match-style "bg=${bg_search_current},fg=${fg_emphasis},bold"
setw -g copy-mode-mark-style          "bg=${error},fg=${bg}"
setw -gq copy-mode-position-style     "bg=${bg_raised},fg=${fg}" # tmux >= 3.6 (-q: bản cũ bỏ qua, không báo lỗi)

# Popup / menu = float nvim (NormalFloat, FloatBorder, PmenuSel)
set  -g popup-style              "bg=${bg_float},fg=${fg}"
set  -g popup-border-style       "fg=${border}"
set  -g menu-style               "bg=${bg_float},fg=${fg}"
set  -g menu-border-style        "fg=${border}"
set  -g menu-selected-style      "bg=${bg_selected},fg=${fg_emphasis},bold"

set  -g display-panes-colour        "${bg_raised}"
set  -g display-panes-active-colour "${accent}"
setw -g clock-mode-colour "${accent}"

set -g @thumbs-bg-color      "${bg_raised}"
set -g @thumbs-fg-color      "${green}"
set -g @thumbs-hint-bg-color "${yellow}"
set -g @thumbs-hint-fg-color "${bg}"
]==]

-- i3: viền/tiêu đề cửa sổ focus = accent, chữ nền tối (= tab hiện tại của tmux, workspace của polybar); còn lại = bg_raised.
-- Mọi chỗ dùng màu nằm ở đây vì i3 không cho file cha dùng biến khai báo trong file include.
-- i3/config include file này. Bar là polybar (màu ở template polybar bên dưới).
local i3 = [==[
# class                 border        bg            text          indicator     child_border
client.focused          ${border_active}       ${border_active}       ${bg}       ${border_active}       ${border_active}
client.focused_inactive ${bg_raised}       ${bg_raised}       ${fg}       ${fg_faint}       ${bg_raised}
client.unfocused        ${bg}       ${bg}       ${fg_muted}       ${bg_raised}       ${bg_raised}
client.urgent           ${error}       ${error}       ${bg}       ${error}       ${error}
client.placeholder      ${bg}       ${bg}       ${fg_muted}       ${bg}       ${bg}
client.background       ${bg}

# Nền desktop + màn hình khoá cùng màu nền nvim. xss-lock: khoá trước khi suspend, $lock cũng đi qua đây
exec_always --no-startup-id xsetroot -solid "${bg}"
exec --no-startup-id xss-lock --transfer-sleep-lock -- i3lock --nofork --ignore-empty-password --color=${bg_hex}
]==]

-- polybar: chỉ màu, bố cục ở polybar/config.ini (kiểu retro: NHÃN mờ + giá trị, chỉ workspace hiện tại có nền accent)
local polybar = [==[
[colors]
bg = ${bg}
; Nền bar trong suốt nhẹ (#AARRGGBB, E6 = 0.9 = opacity của alacritty.toml; cần picom)
bg-bar = #E6${bg_hex}
; Đường kẻ trên của bar (= viền cửa sổ i3 không focus)
line = ${bg_raised}
fg = ${fg}
muted = ${fg_muted}
faint = ${fg_faint}
accent = ${accent}
urgent = ${error}
warn = ${warn}
ok = ${added}
mode = ${prefix}
]==]

-- rofi: chỉ màu, bố cục ở rofi/config.rasi. Launcher = float nvim (NormalFloat, PmenuSel), ký tự khớp = accent như Blink
local rofi = [==[
* {
    bg:       ${bg_float};
    bg-input: ${bg_raised};
    bg-sel:   ${bg_selected};
    fg:       ${fg};
    fg-sel:   ${fg_emphasis};
    muted:    ${fg_muted};
    accent:   ${accent};
    border:   ${border_active};
    urgent:   ${error};
    hl:       bold ${accent}; // highlight không nhận biến bên trong
}
]==]

-- dunst: chỉ màu, bố cục ở dunst/dunstrc. Dunst không có include => chỉ sinh cho theme đang dùng
-- (dunstrc.d/colors.conf, drop-in đè lên dunstrc). Khung = viền cửa sổ i3 (accent / mờ / đỏ), thanh tiến trình = accent.
local dunst = [==[
[global]
background = "${bg_float}"
foreground = "${fg}"
frame_color = "${border_active}"
highlight = "${accent}"

[urgency_low]
foreground = "${fg_muted}"
frame_color = "${fg_faint}"

[urgency_critical]
frame_color = "${error}"
highlight = "${error}"
]==]

-- btop: sinh cho mọi palette (~/.config/btop/themes/<tên>.theme), btop.conf (do btop tự ghi, ngoài repo) trỏ color_theme tới theme đang dùng.
-- Hộp = viền float nvim, chữ nổi = accent, dải màu tải: xanh lá → vàng → đỏ như cpu/ram của tmux.
local btop = [==[
theme[main_bg]="${bg}"
theme[main_fg]="${fg}"
theme[title]="${fg}"
theme[hi_fg]="${accent}"
theme[selected_bg]="${bg_selected}"
theme[selected_fg]="${fg_emphasis}"
theme[inactive_fg]="${fg_faint}"
theme[graph_text]="${fg_muted}"
theme[meter_bg]="${bg_raised}"
theme[proc_misc]="${cyan}"
theme[cpu_box]="${border}"
theme[mem_box]="${border}"
theme[net_box]="${border}"
theme[proc_box]="${border}"
theme[div_line]="${bg_raised}"
theme[temp_start]="${green}"
theme[temp_mid]="${yellow}"
theme[temp_end]="${error}"
theme[cpu_start]="${green}"
theme[cpu_mid]="${yellow}"
theme[cpu_end]="${error}"
theme[free_start]="${green}"
theme[free_mid]="${green}"
theme[free_end]="${cyan}"
theme[cached_start]="${blue}"
theme[cached_mid]="${blue}"
theme[cached_end]="${cyan}"
theme[available_start]="${cyan}"
theme[available_mid]="${cyan}"
theme[available_end]="${green}"
theme[used_start]="${yellow}"
theme[used_mid]="${orange}"
theme[used_end]="${error}"
theme[download_start]="${blue}"
theme[download_mid]="${blue}"
theme[download_end]="${purple}"
theme[upload_start]="${green}"
theme[upload_mid]="${green}"
theme[upload_end]="${yellow}"
theme[process_start]="${green}"
theme[process_mid]="${yellow}"
theme[process_end]="${error}"
]==]

-- lazygit: chỉ khối theme trong lazygit/config.yml (giữa "# theme:begin" và "# theme:end"), theme đang dùng.
-- Viền = tmux (pane active accent, còn lại bg_raised), dòng chọn = PmenuSel nvim.
local lazygit = [==[
  # theme:begin
  theme:
    activeBorderColor: ["${accent}", bold]
    inactiveBorderColor: ["${bg_raised}"]
    searchingActiveBorderColor: ["${yellow}", bold]
    optionsTextColor: ["${accent}"]
    selectedLineBgColor: ["${bg_selected}"]
    inactiveViewSelectedLineBgColor: ["${bg_line}"]
    cherryPickedCommitFgColor: ["${accent}"]
    cherryPickedCommitBgColor: ["${bg_raised}"]
    markedBaseCommitFgColor: ["${accent}"]
    markedBaseCommitBgColor: ["${bg_raised}"]
    unstagedChangesColor: ["${removed}"]
    defaultFgColor: ["${fg}"]
  # theme:end
]==]

-- fzf: ~/.config/fzf/fzfrc cho theme đang dùng, nạp qua FZF_DEFAULT_OPTS_FILE (fzf >= 0.47).
-- Nền = nền terminal (-1), dòng chọn = PmenuSel, ký tự khớp = accent như Blink/rofi.
local fzf = [==[
--color=fg:${fg},bg:-1,fg+:${fg_emphasis},bg+:${bg_selected},gutter:-1
--color=hl:${accent}:bold,hl+:${accent}:bold,query:${fg}
--color=info:${fg_muted},prompt:${accent},pointer:${accent},marker:${added},spinner:${yellow},header:${fg_muted}
--color=border:${bg_raised},label:${fg_muted},separator:${bg_raised},scrollbar:${bg_raised},preview-border:${bg_raised}
]==]

-- yazi: theme đang dùng. theme.toml đè lên theme-dark mặc định (phần không ghi giữ nguyên);
-- header/status kiểu retro chung với polybar/tmux vẽ ở yazi/init.lua, lấy màu từ plugins/palette.yazi (yazi_palette bên dưới).
-- Nền = nền terminal, dòng chọn = PmenuSel, viền = tmux (bg_raised), popup = float nvim.
local yazi = [==[
#:schema https://yazi-rs.github.io/schemas/theme.json

[mgr]
cwd = { fg = "${accent}", bold = true }
find_keyword  = { fg = "${bg}", bg = "${cursearch}", bold = true }
find_position = { fg = "${yellow}" }
symlink_target = { fg = "${fg_muted}", italic = true }
marker_copied   = { fg = "${added}", bg = "${added}" }
marker_cut      = { fg = "${removed}", bg = "${removed}" }
marker_marked   = { fg = "${cyan}", bg = "${cyan}" }
marker_selected = { fg = "${yellow}", bg = "${yellow}" }
border_symbol = "│"
border_style  = { fg = "${bg_raised}" }

[indicator]
parent  = { fg = "${fg}", bg = "${bg_line}" }
current = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
preview = { bg = "${bg_line}" }
padding = { open = " ", close = " " } # giữ thẳng cột với dòng không trỏ

[status]
perm_sep   = { fg = "${fg_faint}" }
perm_type  = { fg = "${blue}" }
perm_read  = { fg = "${yellow}" }
perm_write = { fg = "${red}" }
perm_exec  = { fg = "${green}" }
progress_label  = { fg = "${fg}", bold = true }
progress_normal = { fg = "${accent}", bg = "${bg_raised}" }
progress_error  = { fg = "${error}", bg = "${bg_raised}" }

[which]
mask            = { bg = "${bg_float}" }
border          = { fg = "${border}" }
cand            = { fg = "${accent}", bold = true }
rest            = { fg = "${fg_muted}" }
desc            = { fg = "${fg}" }
separator_style = { fg = "${fg_faint}" }

[confirm]
border  = { fg = "${border}" }
title   = { fg = "${accent}", bold = true }
btn_yes = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
btn_no  = { fg = "${fg_muted}" }

[spot]
border   = { fg = "${border}" }
title    = { fg = "${accent}", bold = true }
tbl_col  = { fg = "${accent}" }
tbl_cell = { fg = "${fg_emphasis}", bg = "${bg_selected}" }

[notify]
title_info  = { fg = "${info}" }
title_warn  = { fg = "${warn}" }
title_error = { fg = "${error}" }

[pick]
border   = { fg = "${border}" }
active   = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
inactive = { fg = "${fg}" }

[input]
border   = { fg = "${border_active}" }
title    = { fg = "${accent}" }
value    = { fg = "${fg}" }
selected = { bg = "${bg_selection}" }

[cmp]
border   = { fg = "${border}" }
active   = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
inactive = { fg = "${fg}" }

[tasks]
border  = { fg = "${border}" }
title   = { fg = "${accent}", bold = true }
hovered = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }

[help]
border  = { fg = "${border}" }
chord   = { fg = "${accent}" }
action  = { fg = "${fg_muted}" }
hovered = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }

# Màu tên file: cùng ý với dircolors (thư mục xanh dương, chạy được xanh lá, ảnh vàng, media tím, nén đỏ)
[filetype]
rules = [
	{ mime = "**/image/*", fg = "${yellow}" },
	{ mime = "**/{audio,video}/*", fg = "${purple}" },
	{ mime = "**/application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}", fg = "${red}" },
	{ mime = "**/application/{pdf,doc,rtf}", fg = "${cyan}" },
	{ mime = "vfs/{absent,stale}", fg = "${fg_faint}" },
	{ url = "*", is = "orphan", fg = "${error}", italic = true },
	{ url = "*", is = "link", fg = "${cyan}" },
	{ url = "*", is = "exec", fg = "${green}" },
	{ url = "*", is = "dummy", fg = "${bg}", bg = "${error}" },
	{ url = "*/", is = "dummy", fg = "${bg}", bg = "${error}" },
	{ url = "*/", fg = "${blue}", bold = true },
	{ url = "*", fg = "${fg}" },
]
]==]

-- Màu cho yazi/init.lua (require("palette")): cùng vai trò màu với tmux/polybar
local yazi_palette = [==[
return {
	bg = "${bg}",
	bg_raised = "${bg_raised}",
	fg = "${fg}",
	fg_muted = "${fg_muted}",
	fg_faint = "${fg_faint}",
	accent = "${accent}",
	red = "${ansi9}",
	green = "${ansi10}",
	yellow = "${ansi11}",
	mode_visual = "${mode_visual}",
	mode_replace = "${mode_replace}",
}
]==]

-- GTK3 (Thunar…): chỉ @define-color, rule ở gtk-3.0/gtk.css (@import file này). Tên t_* để khỏi đụng màu của Adwaita.
local gtk = [==[
@define-color t_bg ${bg};
@define-color t_float ${bg_float};
@define-color t_raised ${bg_raised};
@define-color t_line ${bg_line};
@define-color t_sel_bg ${bg_selected};
@define-color t_sel_fg ${fg_emphasis};
@define-color t_selection ${bg_selection};
@define-color t_fg ${fg};
@define-color t_muted ${fg_muted};
@define-color t_faint ${fg_faint};
@define-color t_accent ${accent};
@define-color t_border ${bg_raised};
@define-color t_focus ${border_active};
@define-color t_error ${error};
@define-color t_warn ${warn};
]==]

local names = {}
for file in vim.fs.dir(root .. "/nvim/lua/theme/palettes") do
	names[#names + 1] = file:match("^(.+)%.lua$")
end
table.sort(names)

for _, name in ipairs(names) do
	local c = theme.colors(name)
	local vars = setmetatable({
		-- prefix khác màu mode Normal (gruvbox: accent cũng vàng)
		prefix = c.mode_normal == c.yellow and c.orange or c.yellow,
		bg_hex = c.bg:sub(2), -- i3lock -c không nhận dấu #
	}, { __index = c })
	local h = header:format(name)
	write(("%s/alacritty/themes/%s.toml"):format(root, name), h .. fill(alacritty, vars))
	local palette = {}
	for i = 0, 15 do
		palette[i + 1] = ("palette = %d=%s"):format(i, c["ansi" .. i])
	end
	write(("%s/ghostty/themes/%s"):format(root, name), h .. fill(ghostty, vars) .. table.concat(palette, "\n") .. "\n")
	write(("%s/tmux/themes/%s.conf"):format(root, name), h .. fill(tmux, vars))
	write(("%s/i3/themes/%s.conf"):format(root, name), h .. fill(i3, vars))
	write(("%s/rofi/themes/%s.rasi"):format(root, name), h:gsub("^#", "//") .. fill(rofi, vars))
	write(("%s/polybar/themes/%s.ini"):format(root, name), h:gsub("^#", ";") .. fill(polybar, vars))
	write(("%s/btop/themes/%s.theme"):format(root, name), h .. fill(btop, vars))
	write(("%s/gtk-3.0/themes/%s.css"):format(root, name), "/* " .. h:sub(3, -2) .. " */\n" .. fill(gtk, vars))
end
print("Đã sinh theme: " .. table.concat(names, ", "))

local use = arg[1]
if use and not vim.tbl_contains(names, use) then
	io.stderr:write(("Không có palette %q (có: %s)\n"):format(use, table.concat(names, ", ")))
	os.exit(1)
end

-- dunst: theme đang dùng = <tên> nếu có, không thì theme đang chọn trong i3/config
local active = use or read(root .. "/i3/config"):match("include ~/%.config/i3/themes/([%w_-]+)%.conf")
if active then
	local c = theme.colors(active)
	write(root .. "/dunst/dunstrc.d/colors.conf", header:format(active) .. fill(dunst, c))
	if vim.fn.executable("dunstctl") == 1 then
		vim.system({ "dunstctl", "reload" }):wait() -- không chạy => lỗi, bỏ qua (D-Bus tự bật dunst lần sau)
	end
	write(root .. "/fzf/fzfrc", header:format(active) .. fill(fzf, c))
	write(root .. "/yazi/theme.toml", header:format(active) .. fill(yazi, c)) -- yazi đang mở: thoát rồi mở lại
	write(root .. "/yazi/plugins/palette.yazi/main.lua", header:format(active):gsub("^#", "--") .. fill(yazi_palette, c))

	-- lazygit: thay khối theme, giữ nguyên phần còn lại
	local lg = root .. "/lazygit/config.yml"
	local s, n = read(lg):gsub("  # theme:begin\n.-  # theme:end\n", function() return fill(lazygit, c) end)
	if n ~= 1 then
		io.stderr:write("lazygit/config.yml: cần đúng một khối # theme:begin … # theme:end\n")
		os.exit(1)
	end
	write(lg, s)

	-- btop.conf do btop tự ghi lại khi thoát => không để trong repo, chỉ sửa dòng color_theme (chưa có thì tạo)
	local bc = vim.fn.expand("~/.config/btop/btop.conf")
	local line = ('color_theme = "%s"'):format(active)
	local ok, cur = pcall(read, bc)
	if not ok then
		if vim.fn.executable("btop") == 1 then -- máy không có btop (vd server) => khỏi tạo ~/.config/btop
			write(bc, line .. "\n")
		end
	else
		local out, m = cur:gsub("\ncolor_theme = [^\n]*", "\n" .. line)
		if m == 0 then
			out = line .. "\n" .. cur
		end
		write(bc, out)
	end
end

if not use then
	return
end

-- Đổi tên theme ở dòng chọn theme của từng config (mỗi file đúng một dòng khớp pattern)
for _, edit in ipairs({
	{ "nvim/init.lua", '(vim%.cmd%.colorscheme%(")[%w_-]+("%))' },
	{ "alacritty/alacritty.toml", '(import = %["~/%.config/alacritty/themes/)[%w_-]+(%.toml"%])' },
	{ "ghostty/config", "(\ntheme = )[%w_-]+(\n)" },
	{ "tmux/tmux.conf", "(source%-file ~/%.config/tmux/themes/)[%w_-]+(%.conf)" },
	{ "i3/config", "(include ~/%.config/i3/themes/)[%w_-]+(%.conf)" },
	{ "rofi/config.rasi", '(@import "~/%.config/rofi/themes/)[%w_-]+(%.rasi")' },
	{ "polybar/config.ini", "(include%-file = ~/%.config/polybar/themes/)[%w_-]+(%.ini)" },
	{ "gtk-3.0/gtk.css", '(@import url%("themes/)[%w_-]+(%.css"%);)' },
}) do
	local path = root .. "/" .. edit[1]
	local s, n = read(path):gsub(edit[2], "%1" .. use .. "%2")
	if n ~= 1 then
		io.stderr:write(("%s: tìm thấy %d dòng chọn theme (cần 1)\n"):format(edit[1], n))
		os.exit(1)
	end
	write(path, s)
end

-- Áp ngay: tmux đang chạy, các nvim đang mở (alacritty tự nạp lại khi config đổi)
if vim.fn.executable("tmux") == 1 and vim.system({ "tmux", "info" }):wait().code == 0 then
	vim.system({ "tmux", "source-file", vim.fn.expand("~/.config/tmux/tmux.conf") }):wait()
end
-- i3 đang chạy: restart (không chỉ reload) để chạy lại exec_always đặt màu nền + polybar/launch.sh
if vim.fn.executable("i3-msg") == 1 and vim.system({ "i3-msg", "-t", "get_version" }):wait().code == 0 then
	vim.system({ "i3-msg", "restart" }):wait()
end
-- GTK3 không tự nạp lại gtk.css (không có settings daemon): tắt Thunar (cả daemon), lần mở sau ăn màu mới
if vim.fn.executable("thunar") == 1 and vim.system({ "pgrep", "-x", "Thunar" }):wait().code == 0 then
	vim.system({ "thunar", "-q" }):wait()
end
for _, sock in ipairs(vim.fn.glob(vim.fn.stdpath("run") .. "/nvim.*.0", false, true)) do
	pcall(function()
		local ch = vim.fn.sockconnect("pipe", sock, { rpc = true })
		vim.rpcrequest(ch, "nvim_command", "colorscheme " .. use)
		vim.fn.chanclose(ch)
	end)
end
print("Đã chuyển sang " .. use .. " (Ghostty: ctrl+shift+, để nạp lại config)")
