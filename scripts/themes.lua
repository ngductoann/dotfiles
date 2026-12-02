-- Sinh theme cho mọi app từ theme base46 (NvChad/base46, như nvim), một nguồn màu duy nhất: màu base_30/base_16 của
-- theme (+ "tên chung" ở nvim/lua/theme/init.lua), tô theo đúng chỗ giao diện NvChad dùng (xem đầu phần template).
--   mọi theme base46: <app>/themes/<tên>.* của alacritty, ghostty, tmux, sway, waybar, fuzzel, btop, gtk-3.0
--   theme đang dùng: dunst/dunstrc.d/colors.conf · swaylock/config · fzf/fzfrc · yazi/theme.toml · khối theme của lazygit/config.yml · color_theme của ~/.config/btop/btop.conf
-- Dùng:
--   nvim -l scripts/themes.lua          sinh lại file cho mọi theme (sau khi update base46 / sửa template), xoá file
--                                       của theme không còn
--   nvim -l scripts/themes.lua <tên>    sinh lại theme đó + đổi theme cho mọi app (lua/chadrc.lua của nvim, nvim
--                                       đang mở nạp lại). Theme picker của nvim (<leader>th) gọi lệnh này.
-- Thường gọi qua scripts/link-dotfiles.sh [<tên>]: sinh + link file theme mới + đổi theme trong một lệnh.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(arg[0])))
vim.opt.rtp:prepend(root .. "/nvim")
-- base46 + NvChad/ui (nvconfig) do vim.pack cài (nvim/lua/plugins/nvchad.lua)
for _, plugin in ipairs({ "base46", "ui" }) do
	local dir = vim.fn.stdpath("data") .. "/site/pack/core/opt/" .. plugin
	if not vim.uv.fs_stat(dir) then
		io.stderr:write(("Thiếu plugin %s (%s): mở nvim một lần để vim.pack cài\n"):format(plugin, dir))
		os.exit(1)
	end
	vim.opt.rtp:append(dir)
end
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

local header =
	"# Sinh từ theme base46 %q bởi scripts/themes.lua: đừng sửa tay, sửa template / nvim/lua/theme rồi chạy lại.\n"

-- Template dùng thẳng tên màu base_30 / base_16 của base46 (black, darker_black, black2, one_bg…, lightbg,
-- statusline_bg, nord_blue, base02…) + "tên chung" (bg, fg, mode_*, search_*…) ở nvim/lua/theme/init.lua. Comment
-- ghi group NvChad tương ứng => app nào cũng tô đúng chỗ NvChad tô:
--   thanh trạng thái = statusline "default" của NvChad (integrations/statusline/default.lua): nền statusline_bg,
--     khối mode (St_*Mode: chữ black đậm trên màu mode) + khe grey (St_EmptySpace) + ô chữ lightbg (St_file),
--     thông tin chữ trên nền thanh (St_gitIcons, diagnostics, St_Lsp), cuối thanh là cặp ô [icon nền màu][chữ nền
--     lightbg]: cwd (St_cwd_*: red) và vị trí (St_pos_*: green). Góc vuông (separator_style "block").
--   dải tab = tabufline (integrations/tbline.lua): nền TbFill black2, tab hiện tại TbBufOn (nền black = nền editor,
--     chữ white), tab khác TbBufOff (chữ light_grey), nút TbThemeToggleBtn (one_bg3) / TbCloseAllBufsBtn (red)
--   picker / popup / thông báo = telescope "borderless" (integrations/snacks.lua): khối darker_black không viền,
--     ô nhập black2, tiêu đề chip chữ black trên nền red (preview: green), mục chọn black2, ký tự khớp blue
--   menu = Pmenu (defaults.lua): nền one_bg, mục chọn pmenu_bg chữ black
--   viền focus = FloatBorder (blue), vạch ngăn = WinSeparator (line)
local alacritty = [==[
[colors.primary]
background = "${bg}"
foreground = "${fg}"

[colors.cursor]
text = "${bg}"
cursor = "${fg}"

# Visual
[colors.selection]
text = "CellForeground"
background = "${base02}"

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

# Tìm kiếm = Search / IncSearch của nvim · hint = tmux-thumbs · footer = statusline
[colors.search]
matches = { foreground = "${search_fg}", background = "${search_bg}" }
focused_match = { foreground = "${cursearch_fg}", background = "${cursearch_bg}" }

[colors.hints]
start = { foreground = "${black}", background = "${yellow}" }
end = { foreground = "${green}", background = "${one_bg}" }

[colors.footer_bar]
foreground = "${white}"
background = "${statusline_bg}"
]==]

local ghostty = [==[
background = ${bg}
foreground = ${fg}
cursor-color = ${fg}
cursor-text = ${bg}
selection-background = ${base02}
selection-foreground = cell-foreground
search-foreground = ${search_fg}
search-background = ${search_bg}
search-selected-foreground = ${cursearch_fg}
search-selected-background = ${cursearch_bg}
]==]

-- tmux (status ở trên) = tabufline + đuôi statusline của NvChad. Bố cục, glyph (@i-*, @win-icon) và lệnh dùng @title
-- ở tmux/tmux.conf; đây chỉ có màu + format. @transparent (tmux.conf đọc từ ghostty/config, scripts/opacity.sh đổi)
-- => nền thanh = nền terminal như glassy của base46 (TbFill/StatusLine => NONE).
--   #[bg=..]#[fg=..] tách riêng: dấu phẩy trong #[...] nằm trong #{?...} bị hiểu là dấu phân cách điều kiện
local tmux = [==[
set -g status-style "bg=#{?@transparent,default,${black2}},fg=${light_grey}"
set -g window-style        "bg=default"
set -g window-active-style "bg=default"

# Chip tiêu đề (= SnacksPickerTitle / TelescopePromptTitle): popup lazygit/terminal, menu (tmux.conf)
set -g @title "#[bg=${red}]#[fg=${black}]#[bold]"

# Trái: khối mode + khe grey như đầu statusline NvChad (St_*Mode + St_EmptySpace)
#   thường = St_NormalMode (nord_blue) · đang nhấn prefix = St_CommandMode · copy mode = St_VisualMode
set -g @mode-bg "#{?client_prefix,${mode_command},#{?pane_in_mode,${mode_visual},${mode_normal}}}"
set -g @mode-icon "#{?client_prefix,#{@i-prefix},#{?pane_in_mode,#{@i-copy},#{@i-session}}}"
set -g status-left "#[bg=#{E:@mode-bg}]#[fg=${black}]#[bold] #{E:@mode-icon}#S #[nobold]#[bg=${grey}] #[default]"

# Tab (window) = buffer của tabufline: hiện tại = TbBufOn (chữ white trên nền black = màu "terminal": "default" trong
#   status là nền thanh), không có nút đóng · tab khác = TbBufOff (chữ light_grey trên nền thanh).
#   Cờ sau tên: @i-activity đỏ = có output mới (= TbBufOffModified) · @i-bell (tab đỏ) · @i-zoom
setw -g window-status-separator ""
setw -g window-status-format "\
#{?window_bell_flag,#[fg=${red}],#[fg=${light_grey}]}  #I #{E:@win-icon} #W\
#{?window_zoomed_flag, #{@i-zoom},}#{?window_bell_flag, #{@i-bell},#{?window_activity_flag, #[fg=${red}]#{@i-activity},}}   "
setw -g window-status-current-format "\
#[bg=terminal]#[fg=${white}]#[bold]  #I #{E:@win-icon} #W#{?window_zoomed_flag, #{@i-zoom},}#[nobold]   "

# Sau tab: SYNC (gõ vào mọi pane!) = khối đỏ như TbCloseAllBufsBtn
set -g @status-mode "#{?synchronize-panes, #[bg=${red}]#[fg=${black}]#[bold] #{@i-sync}SYNC #[nobold]#[default],}"

# Phải = đuôi statusline NvChad: thông tin chữ trên nền thanh (icon màu như diagnostics/St_Lsp + số St_gitIcons),
#   rồi ô cwd (St_cwd_icon: icon nền red + St_cwd_text: tên thư mục của pane trên nền lightbg) và ô giờ (St_pos_icon
#   nền green + St_pos_text chữ green trên lightbg). Quá ngưỡng (@cpu_high_thresh / @ram_high_thresh) => số red đậm.
set -g @cpu_low_fg_color  "#[fg=${stl_info}]"
set -g @cpu_high_fg_color "#[fg=${red}]#[bold]"
set -g @ram_low_fg_color  "#[fg=${stl_info}]"
set -g @ram_high_fg_color "#[fg=${red}]#[bold]"
#   Hẹp (NvChad ẩn cwd khi < 85 cột): < 100 cột ẩn cpu/mem/host, < 70 cột ẩn ô cwd
set -g status-right "\
#{?#{e|<:#{client_width},100},,\
#[fg=${green}]#{@i-cpu}#{cpu_fg_color}#{cpu_percentage}#[nobold]  \
#[fg=${purple}]#{@i-mem}#{ram_fg_color}#{ram_percentage}#[nobold]  \
#[fg=${nord_blue}]#{@i-host}#h  }\
#{?#{e|<:#{client_width},70},,#[bg=${red}]#[fg=${one_bg}] #{@i-dir}#[bg=${lightbg}]#[fg=${white}] #{b:pane_current_path} }\
#[bg=${green}]#[fg=${black}] #{@i-time}#[bg=${lightbg}]#[fg=${green}] %H:%M #[default]"

# Pane: vạch ngăn WinSeparator (line), pane active viền FloatBorder (blue). Tiêu đề trên viền (chỉ khi > 1 pane)
#   = cặp ô của statusline: active [số pane nền blue][lệnh trên lightbg] · khác [one_bg3][black2, chữ light_grey]
set  -g pane-border-style        "fg=${line}"
set  -g pane-active-border-style "fg=${blue}"
set  -g pane-border-format "#{?pane_active,\
#[bg=${blue}]#[fg=${black}]#[bold] #P #[nobold]#[bg=${lightbg}]#[fg=${white}] #{E:@win-icon} #{pane_current_command} ,\
#[bg=${one_bg3}]#[fg=${light_grey}] #P #[bg=${black2}] #{E:@win-icon} #{pane_current_command} }#[default]"

# Dòng lệnh / thông báo = ô prompt telescope (TelescopePromptNormal: nền black2)
set  -g message-style            "bg=${black2},fg=${white}"
set  -g message-command-style    "bg=${black2},fg=${white}"

# Copy mode: chọn = Visual, kết quả tìm = Search, kết quả hiện tại = IncSearch
setw -g mode-style                    "bg=${base02}"
setw -g copy-mode-match-style         "bg=${search_bg},fg=${search_fg}"
setw -g copy-mode-current-match-style "bg=${cursearch_bg},fg=${cursearch_fg},bold"
setw -g copy-mode-mark-style          "bg=${red},fg=${black}"
setw -gq copy-mode-position-style     "bg=${black2},fg=${white}" # tmux >= 3.6 (-q: bản cũ bỏ qua)

# Popup = telescope borderless: khối darker_black, viền "padded" cùng nền (tmux.conf), tiêu đề chip @title.
# Menu = Pmenu: nền one_bg, mục chọn PmenuSel (pmenu_bg, chữ black)
set  -g popup-style              "bg=${darker_black},fg=${fg}"
set  -g popup-border-style       "bg=${darker_black},fg=${darker_black}"
set  -g menu-style               "bg=${one_bg},fg=${fg}"
set  -g menu-border-style        "bg=${one_bg},fg=${one_bg}"
set  -g menu-selected-style      "bg=${pmenu_bg},fg=${black},bold"

set  -g display-panes-colour        "${grey}"
set  -g display-panes-active-colour "${blue}"
setw -g clock-mode-colour "${blue}"

set -g @thumbs-bg-color      "${darker_black}"
set -g @thumbs-fg-color      "${green}"
set -g @thumbs-hint-bg-color "${yellow}"
set -g @thumbs-hint-fg-color "${black}"
]==]

-- sway: tiêu đề cửa sổ (tab/stacked, floating) = buffer tabufline: focus TbBufOn (nền black chữ white), còn lại
-- TbBufOff (nền black2 chữ light_grey); viền focus = FloatBorder (blue), viền khác = WinSeparator (line).
local sway = [==[
# class                 border        bg            text          indicator     child_border
client.focused          ${black}      ${black}      ${white}      ${blue}       ${blue}
client.focused_inactive ${black2}     ${black2}     ${white}      ${line}       ${line}
client.unfocused        ${black2}     ${black2}     ${light_grey} ${line}       ${line}
client.urgent           ${red}        ${red}        ${black}      ${red}        ${red}
client.placeholder      ${black}      ${black}      ${light_grey} ${black}      ${black}
client.background       ${black}

# Nền desktop khi không có ảnh nền (ảnh nền ở sway/config đè lên nếu có)
output * bg ${black} solid_color
]==]

-- swaylock: theme đang dùng (swaylock không có include => sinh thẳng ~/.config/swaylock/config). Ảnh nền mờ do
-- sway/lock.sh thêm. Vòng tròn theo màu mode statusline NvChad: lõi darker_black (float) hơi trong, vành St_NormalMode
-- (nord_blue); gõ phím = St_InsertMode, xoá = St_ReplaceMode, đang kiểm tra = blue, sai = red, Caps Lock = yellow.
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
color=${bg_hex}
scaling=fill
line-uses-inside
separator-color=00000000
key-hl-color=${mode_insert_hex}
bs-hl-color=${mode_replace_hex}
caps-lock-key-hl-color=${yellow_hex}
caps-lock-bs-hl-color=${mode_replace_hex}
inside-color=${darker_black_hex}d9
inside-clear-color=${darker_black_hex}d9
inside-caps-lock-color=${darker_black_hex}d9
inside-ver-color=${darker_black_hex}d9
inside-wrong-color=${darker_black_hex}d9
ring-color=${mode_normal_hex}
ring-clear-color=${mode_replace_hex}
ring-caps-lock-color=${yellow_hex}
ring-ver-color=${blue_hex}
ring-wrong-color=${red_hex}
text-color=${white_hex}
text-clear-color=${mode_replace_hex}
text-caps-lock-color=${yellow_hex}
text-ver-color=${blue_hex}
text-wrong-color=${red_hex}
layout-bg-color=00000000
layout-border-color=00000000
layout-text-color=${light_grey_hex}
]==]

-- waybar: chỉ @define-color (tên = tên base46), rule ở waybar/style.css (@import file này): waybar = statusline
-- NvChad trải hết bề ngang đáy màn hình (cùng chỗ với statusline của nvim), workspace = tab của tabufline.
local waybar = [==[
@define-color black ${black};
@define-color darker_black ${darker_black};
@define-color black2 ${black2};
@define-color one_bg ${one_bg};
@define-color one_bg2 ${one_bg2};
@define-color one_bg3 ${one_bg3};
@define-color grey ${grey};
@define-color grey_fg ${grey_fg};
@define-color light_grey ${light_grey};
@define-color stl_info ${stl_info};
@define-color white ${white};
@define-color fg ${fg};
@define-color line ${line};
@define-color statusline_bg ${statusline_bg};
@define-color lightbg ${lightbg};
@define-color pmenu_bg ${pmenu_bg};
@define-color red ${red};
@define-color orange ${orange};
@define-color yellow ${yellow};
@define-color green ${green};
@define-color cyan ${cyan};
@define-color blue ${blue};
@define-color nord_blue ${nord_blue};
@define-color purple ${purple};
@define-color dark_purple ${dark_purple};
@define-color teal ${teal};
@define-color mode_normal ${mode_normal};
@define-color mode_replace ${mode_replace};
]==]

-- fuzzel: chỉ màu (RRGGBBAA, không có #), bố cục ở fuzzel/fuzzel.ini. = picker telescope borderless của NvChad:
--   khối darker_black không viền, prompt red (TelescopePromptPrefix), chữ gõ white, mục chọn black2 chữ white
--   (TelescopeSelection), ký tự khớp blue (TelescopeMatching), đếm / placeholder grey_fg.
local fuzzel = [==[
[colors]
background=${darker_black_hex}ff
text=${fg_hex}ff
prompt=${red_hex}ff
placeholder=${grey_fg_hex}ff
input=${white_hex}ff
match=${blue_hex}ff
selection=${black2_hex}ff
selection-text=${white_hex}ff
selection-match=${blue_hex}ff
counter=${grey_fg_hex}ff
border=${darker_black_hex}ff
]==]

-- dunst: màu + format (cần màu của theme), bố cục ở dunst/dunstrc. Dunst không có include => chỉ sinh cho theme đang
-- dùng (dunstrc.d/colors.conf, drop-in đè lên dunstrc). Như thông báo snacks của nvim (plugins/snacks.lua): khối
-- darker_black không viền, tiêu đề = chip tên app (chữ black đậm trên màu mức như integration notify của base46:
-- thường green, low grey, khẩn red + khung red). Thanh tiến trình OSD = blue. Rule OSD [system_osd] của dunstrc
-- (format "%s") đè format thường (OSD luôn urgency normal).
local dunst = [==[
[global]
background = "${darker_black}"
foreground = "${fg}"
frame_color = "${darker_black}"
highlight = "${blue}"
format = "<span background='${green}' foreground='${black}'><b> %a </b></span>  <b>%s</b>\n%b"

[urgency_low]
foreground = "${light_grey}"
frame_color = "${darker_black}"

[urgency_critical]
frame_color = "${red}"
highlight = "${red}"

[nvchad_low]
msg_urgency = low
format = "<span background='${grey}' foreground='${white}'><b> %a </b></span>  <b>%s</b>\n%b"

[nvchad_critical]
msg_urgency = critical
format = "<span background='${red}' foreground='${black}'><b> %a </b></span>  <b>%s</b>\n%b"
]==]

-- btop: sinh cho mọi theme (~/.config/btop/themes/<tên>.theme), btop.conf (do btop tự ghi, ngoài repo) trỏ color_theme
-- tới theme đang dùng. Hộp = viền telescope "bordered" (one_bg3), chữ nổi / phím = red (TelescopePromptPrefix), dòng
-- chọn = TelescopeSelection (black2), dải màu tải: green → yellow → red như cpu/ram của tmux.
local btop = [==[
theme[main_bg]="${bg}"
theme[main_fg]="${fg}"
theme[title]="${white}"
theme[hi_fg]="${red}"
theme[selected_bg]="${black2}"
theme[selected_fg]="${white}"
theme[inactive_fg]="${grey}"
theme[graph_text]="${light_grey}"
theme[meter_bg]="${one_bg}"
theme[proc_misc]="${cyan}"
theme[cpu_box]="${one_bg3}"
theme[mem_box]="${one_bg3}"
theme[net_box]="${one_bg3}"
theme[proc_box]="${one_bg3}"
theme[div_line]="${line}"
theme[temp_start]="${green}"
theme[temp_mid]="${yellow}"
theme[temp_end]="${red}"
theme[cpu_start]="${green}"
theme[cpu_mid]="${yellow}"
theme[cpu_end]="${red}"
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
theme[used_end]="${red}"
theme[download_start]="${blue}"
theme[download_mid]="${blue}"
theme[download_end]="${purple}"
theme[upload_start]="${green}"
theme[upload_mid]="${green}"
theme[upload_end]="${yellow}"
theme[process_start]="${green}"
theme[process_mid]="${yellow}"
theme[process_end]="${red}"
]==]

-- lazygit: chỉ khối theme trong lazygit/config.yml (giữa "# theme:begin" và "# theme:end"), theme đang dùng.
-- Viền khung focus = FloatBorder (blue) như pane tmux, khung khác one_bg3, dòng chọn = CursorLine (black2).
local lazygit = [==[
  # theme:begin
  theme:
    activeBorderColor: ["${blue}", bold]
    inactiveBorderColor: ["${one_bg3}"]
    searchingActiveBorderColor: ["${yellow}", bold]
    optionsTextColor: ["${blue}"]
    selectedLineBgColor: ["${black2}"]
    inactiveViewSelectedLineBgColor: ["${one_bg}"]
    cherryPickedCommitFgColor: ["${blue}"]
    cherryPickedCommitBgColor: ["${one_bg}"]
    markedBaseCommitFgColor: ["${blue}"]
    markedBaseCommitBgColor: ["${one_bg}"]
    unstagedChangesColor: ["${red}"]
    defaultFgColor: ["${fg}"]
  # theme:end
]==]

-- fzf: ~/.config/fzf/fzfrc cho theme đang dùng, nạp qua FZF_DEFAULT_OPTS_FILE (fzf >= 0.47). = picker telescope:
-- nền terminal (-1), dòng chọn black2 chữ white, ký tự khớp blue, prompt / con trỏ red, viền one_bg3.
local fzf = [==[
--color=fg:${fg},bg:-1,fg+:${white},bg+:${black2},gutter:-1
--color=hl:${blue}:bold,hl+:${blue}:bold,query:${white}
--color=info:${grey_fg},prompt:${red},pointer:${red},marker:${green},spinner:${yellow},header:${grey_fg}
--color=border:${one_bg3},label:${light_grey},separator:${line},scrollbar:${one_bg3},preview-border:${one_bg3}
]==]

-- yazi: theme đang dùng. theme.toml đè lên theme mặc định (phần không ghi giữ nguyên); header (= tabufline) và
-- status (= statusline NvChad) vẽ ở yazi/init.lua, màu lấy từ plugins/palette.yazi (yazi_palette bên dưới).
-- Thư mục = folder_bg (NvimTreeFolderName), dòng chọn one_bg2 chữ white, vạch chia cột = WinSeparator (line).
-- Popup của yazi không tô nền được => viền FloatBorder (blue), tiêu đề chip red, mục chọn = PmenuSel.
local yazi = [==[
#:schema https://yazi-rs.github.io/schemas/theme.json

[mgr]
cwd = { fg = "${folder_bg}", bold = true }
find_keyword  = { fg = "${cursearch_fg}", bg = "${cursearch_bg}", bold = true }
find_position = { fg = "${yellow}" }
symlink_target = { fg = "${light_grey}", italic = true }
marker_copied   = { fg = "${green}", bg = "${green}" }
marker_cut      = { fg = "${red}", bg = "${red}" }
marker_marked   = { fg = "${cyan}", bg = "${cyan}" }
marker_selected = { fg = "${yellow}", bg = "${yellow}" }
border_symbol = "│"
border_style  = { fg = "${line}" }

[indicator]
parent  = { fg = "${fg}", bg = "${one_bg}" }
current = { fg = "${white}", bg = "${one_bg2}", bold = true }
preview = { bg = "${one_bg}" }
padding = { open = " ", close = " " } # giữ thẳng cột với dòng không trỏ

[status]
overall    = { bg = "${statusline_bg}" }
perm_sep   = { fg = "${grey}" }
perm_type  = { fg = "${blue}" }
perm_read  = { fg = "${yellow}" }
perm_write = { fg = "${red}" }
perm_exec  = { fg = "${green}" }
progress_label  = { fg = "${white}", bold = true }
progress_normal = { fg = "${blue}", bg = "${one_bg}" }
progress_error  = { fg = "${red}", bg = "${one_bg}" }

[which]
mask            = { bg = "${darker_black}" }
border          = { fg = "${blue}" }
cand            = { fg = "${blue}", bold = true }
rest            = { fg = "${light_grey}" }
desc            = { fg = "${fg}" }
separator_style = { fg = "${grey}" }

[confirm]
border  = { fg = "${blue}" }
title   = { fg = "${black}", bg = "${red}", bold = true }
btn_yes = { fg = "${black}", bg = "${pmenu_bg}", bold = true }
btn_no  = { fg = "${light_grey}" }

[spot]
border   = { fg = "${blue}" }
title    = { fg = "${black}", bg = "${red}", bold = true }
tbl_col  = { fg = "${blue}" }
tbl_cell = { fg = "${black}", bg = "${pmenu_bg}" }

[notify]
title_info  = { fg = "${green}" }
title_warn  = { fg = "${orange}" }
title_error = { fg = "${red}" }

[pick]
border   = { fg = "${blue}" }
active   = { fg = "${black}", bg = "${pmenu_bg}", bold = true }
inactive = { fg = "${fg}" }

[input]
border   = { fg = "${blue}" }
title    = { fg = "${black}", bg = "${red}", bold = true }
value    = { fg = "${white}" }
selected = { bg = "${base02}" }

[cmp]
border   = { fg = "${blue}" }
active   = { fg = "${black}", bg = "${pmenu_bg}", bold = true }
inactive = { fg = "${fg}" }

[tasks]
border  = { fg = "${blue}" }
title   = { fg = "${black}", bg = "${red}", bold = true }
hovered = { fg = "${black}", bg = "${pmenu_bg}", bold = true }

[help]
border  = { fg = "${blue}" }
chord   = { fg = "${blue}" }
action  = { fg = "${light_grey}" }
hovered = { fg = "${black}", bg = "${pmenu_bg}", bold = true }

# Màu tên file: cùng ý với dircolors (thư mục = folder_bg như nvim-tree, chạy được green, ảnh yellow, media purple, nén red)
[filetype]
rules = [
	{ mime = "**/image/*", fg = "${yellow}" },
	{ mime = "**/{audio,video}/*", fg = "${purple}" },
	{ mime = "**/application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}", fg = "${red}" },
	{ mime = "**/application/{pdf,doc,rtf}", fg = "${cyan}" },
	{ mime = "vfs/{absent,stale}", fg = "${grey}" },
	{ url = "*", is = "orphan", fg = "${red}", italic = true },
	{ url = "*", is = "link", fg = "${cyan}" },
	{ url = "*", is = "exec", fg = "${green}" },
	{ url = "*", is = "dummy", fg = "${black}", bg = "${red}" },
	{ url = "*/", is = "dummy", fg = "${black}", bg = "${red}" },
	{ url = "*/", fg = "${folder_bg}", bold = true },
	{ url = "*", fg = "${fg}" },
]
]==]

-- Màu cho yazi/init.lua (require("palette")): tên base46 như statusline / tabufline của NvChad
local yazi_palette = [==[
return {
	black = "${black}",
	black2 = "${black2}",
	one_bg = "${one_bg}",
	one_bg3 = "${one_bg3}",
	grey = "${grey}",
	light_grey = "${light_grey}",
	stl_info = "${stl_info}", -- St_gitIcons
	white = "${white}",
	fg = "${fg}",
	lightbg = "${lightbg}",
	statusline_bg = "${statusline_bg}",
	red = "${red}",
	green = "${green}",
	yellow = "${yellow}",
	blue = "${blue}",
	nord_blue = "${nord_blue}",
	purple = "${purple}",
	folder_bg = "${folder_bg}",
	mode_normal = "${mode_normal}", -- St_NormalMode
	mode_visual = "${mode_visual}", -- St_VisualMode (chọn)
	mode_replace = "${mode_replace}", -- St_ReplaceMode (bỏ chọn)
}
]==]

-- GTK3 (Thunar…): chỉ @define-color, rule ở gtk-3.0/gtk.css (@import file này). Tên t_* để khỏi đụng màu của Adwaita.
-- Nền = Normal, sidebar/thanh công cụ = NormalFloat (darker_black), dòng chọn one_bg2 chữ white, viền focus blue.
local gtk = [==[
@define-color t_bg ${bg};
@define-color t_float ${darker_black};
@define-color t_raised ${one_bg};
@define-color t_line ${black2};
@define-color t_sel_bg ${one_bg2};
@define-color t_sel_fg ${white};
@define-color t_selection ${base02};
@define-color t_fg ${fg};
@define-color t_muted ${light_grey};
@define-color t_faint ${grey};
@define-color t_accent ${blue};
@define-color t_border ${line};
@define-color t_focus ${blue};
@define-color t_error ${red};
@define-color t_warn ${yellow};
]==]

local names = theme.list()

-- Biến cho template: màu đã giải + <tên>_hex (màu không có dấu #: swaylock, fuzzel RRGGBBAA). Thiếu tên => lỗi
local function template_vars(c)
	return setmetatable({}, {
		__index = function(_, k)
			local base = k:match("^(.+)_hex$")
			return base and c[base]:sub(2) or c[k]
		end,
	})
end

local use = arg[1]
if use and not vim.tbl_contains(names, use) then
	io.stderr:write(("Không có theme base46 %q (có: %s)\n"):format(use, table.concat(names, ", ")))
	os.exit(1)
end

-- Thư mục theme của từng app => đuôi file
local outputs = {
	{ "alacritty/themes", ".toml" },
	{ "ghostty/themes", "" },
	{ "tmux/themes", ".conf" },
	{ "sway/themes", ".conf" },
	{ "waybar/themes", ".css" },
	{ "fuzzel/themes", ".ini" },
	{ "btop/themes", ".theme" },
	{ "gtk-3.0/themes", ".css" },
}

-- Có <tên>: chỉ sinh theme đó; không: mọi theme + xoá file của theme không còn (vd palette port tay cũ)
local targets = use and { use } or names
if not use then
	local keep = {}
	for _, name in ipairs(names) do
		keep[name] = true
	end
	for _, out in ipairs(outputs) do
		local dir = root .. "/" .. out[1]
		if vim.uv.fs_stat(dir) then
			for file in vim.fs.dir(dir) do
				local name = out[2] == "" and file or file:match("^(.+)" .. vim.pesc(out[2]) .. "$")
				if name and not keep[name] then
					os.remove(dir .. "/" .. file)
				end
			end
		end
	end
end

for _, name in ipairs(targets) do
	local c = theme.colors(name)
	local vars = template_vars(c)
	local h = header:format(name)
	write(("%s/alacritty/themes/%s.toml"):format(root, name), h .. fill(alacritty, vars))
	local palette = {}
	for i = 0, 15 do
		palette[i + 1] = ("palette = %d=%s"):format(i, c["ansi" .. i])
	end
	write(("%s/ghostty/themes/%s"):format(root, name), h .. fill(ghostty, vars) .. table.concat(palette, "\n") .. "\n")
	write(("%s/tmux/themes/%s.conf"):format(root, name), h .. fill(tmux, vars))
	write(("%s/sway/themes/%s.conf"):format(root, name), h .. fill(sway, vars))
	write(("%s/waybar/themes/%s.css"):format(root, name), "/* " .. h:sub(3, -2) .. " */\n" .. fill(waybar, vars))
	write(("%s/fuzzel/themes/%s.ini"):format(root, name), h .. fill(fuzzel, vars))
	write(("%s/btop/themes/%s.theme"):format(root, name), h .. fill(btop, vars))
	write(("%s/gtk-3.0/themes/%s.css"):format(root, name), "/* " .. h:sub(3, -2) .. " */\n" .. fill(gtk, vars))
end
print(("Đã sinh %d theme"):format(#targets))

-- dunst: theme đang dùng = <tên> nếu có, không thì theme đang chọn trong sway/config
local active = use or read(root .. "/sway/config"):match("include ~/%.config/sway/themes/([%w_-]+)%.conf")
if active then
	local c = template_vars(theme.colors(active))
	write(root .. "/dunst/dunstrc.d/colors.conf", header:format(active) .. fill(dunst, c))
	if vim.fn.executable("dunstctl") == 1 then
		vim.system({ "dunstctl", "reload" }):wait() -- không chạy => lỗi, bỏ qua (D-Bus tự bật dunst lần sau)
	end
	write(root .. "/fzf/fzfrc", header:format(active) .. fill(fzf, c))
	write(root .. "/yazi/theme.toml", header:format(active) .. fill(yazi, c)) -- yazi đang mở: thoát rồi mở lại
	write(root .. "/yazi/plugins/palette.yazi/main.lua", header:format(active):gsub("^#", "--") .. fill(yazi_palette, c))
	write(root .. "/swaylock/config", header:format(active) .. fill(swaylock, c))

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
	{ "nvim/lua/chadrc.lua", '(\n%s*theme = ")[%w_-]+(",)' },
	{ "alacritty/alacritty.toml", '(import = %["~/%.config/alacritty/themes/)[%w_-]+(%.toml"%])' },
	{ "ghostty/config", "(\ntheme = )[%w_-]+(\n)" },
	{ "tmux/tmux.conf", "(source%-file ~/%.config/tmux/themes/)[%w_-]+(%.conf)" },
	{ "sway/config", "(include ~/%.config/sway/themes/)[%w_-]+(%.conf)" },
	{ "waybar/style.css", '(@import url%("themes/)[%w_-]+(%.css"%);)' },
	{ "fuzzel/fuzzel.ini", "(include=~/%.config/fuzzel/themes/)[%w_-]+(%.ini)" },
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
-- sway đang chạy: reload là đủ (màu client.*, nền; waybar tự nạp lại style.css)
if vim.fn.executable("swaymsg") == 1 and vim.system({ "swaymsg", "-t", "get_version" }):wait().code == 0 then
	vim.system({ "swaymsg", "reload" }):wait()
end
-- GTK3 không tự nạp lại gtk.css (không có settings daemon): tắt Thunar (cả daemon), lần mở sau ăn màu mới
if vim.fn.executable("thunar") == 1 and vim.system({ "pgrep", "-x", "Thunar" }):wait().code == 0 then
	vim.system({ "thunar", "-q" }):wait()
end
-- nvim đang mở: đọc lại chadrc + nạp theme base46 (trừ nvim vừa gọi script từ theme picker: đã đổi rồi)
for _, sock in ipairs(vim.fn.glob(vim.fn.stdpath("run") .. "/nvim.*.0", false, true)) do
	if sock ~= vim.env.NVIM_THEMES_SKIP then
		pcall(function()
			local ch = vim.fn.sockconnect("pipe", sock, { rpc = true })
			vim.rpcrequest(ch, "nvim_exec_lua", "require('plugins.nvchad').reload(...)", { use })
			vim.fn.chanclose(ch)
		end)
	end
end
-- Ghostty (>= 1.2) nạp lại config khi nhận SIGUSR2
vim.system({ "pkill", "-USR2", "-x", "ghostty" }):wait()
print("Đã chuyển sang " .. use)
