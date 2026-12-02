-- Sinh theme cho mọi app từ theme base46 (NvChad/base46, như nvim), một nguồn màu duy nhất: base_30/base_16 của
-- theme => "Tên chung" + vai trò ở nvim/lua/theme/init.lua.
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
focused_match = { foreground = "${fg_search_current}", background = "${bg_search_current}" }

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
search-selected-foreground = ${fg_search_current}
search-selected-background = ${bg_search_current}
]==]

-- Bố cục status bar giải thích ở tmux/tmux.conf. Kiểu "viên thuốc" bo tròn = statusline nvim, waybar, yazi:
--   khối đặc màu mode (session, host = khối mode/vị trí của statusline), khối nhạt bar_soft (tab hiện tại = file của
--   winbar), còn lại chữ trung tính thẳng trên nền bar, ngăn bằng khoảng trắng. Glyph: ${rd_l} ${rd_r} = khối đặc
--   hai đầu viên thuốc (tô màu = khối, nền = nền bar). Glyph thông tin là option @i-* / @win-icon ở tmux/tmux.conf.
local tmux = [==[
# Nền "default" = nền terminal (background-opacity của ghostty/config) => trong suốt cùng terminal, khớp nvim transparent
set -g status-style "bg=default,fg=${fg}"
set -g window-style        "bg=default"
set -g window-active-style "bg=default"

# Viên thuốc như statusline nvim: (session)  1 tab  (2 hiện tại)  3 tab      ngày  giờ      cpu  mem  (host)
#   #[bg=..]#[fg=..] tách riêng: dấu phẩy trong #[...] nằm trong #{?...} sẽ bị hiểu là dấu phân cách điều kiện

# Trái: session = khối đặc màu mode (= khối mode statusline nvim). Thường = mode_normal · prefix = prefix · copy mode = mode_visual
set -g @mode-bg "#{?client_prefix,${prefix},#{?pane_in_mode,${mode_visual},${mode_normal}}}"
set -g @mode-icon "#{?client_prefix,#{@i-prefix},#{?pane_in_mode,#{@i-copy},#{@i-session}}}"
set -g status-left "#[fg=#{E:@mode-bg}]#[bg=default]${rd_l}#[bg=#{E:@mode-bg}]#[fg=${bg}]#[bold]#{E:@mode-icon}#S#[nobold]\
#[fg=#{E:@mode-bg}]#[bg=default]${rd_r} "

# Tab: hiện tại = viên nhạt bar_soft chữ bar_soft_fg (= file winbar nvim, workspace waybar), tab khác = chữ mờ.
#   Tab khác có 1 khoảng trắng mỗi bên đúng chỗ hai đầu viên thuốc => đổi tab không làm chữ nhảy.
#   cờ sau tên: @i-activity có output mới · @i-bell bell · @i-zoom zoom
setw -g window-status-separator " "
setw -g window-status-format "#[bg=default]\
#{?window_bell_flag,#[fg=${error}],#{?window_activity_flag,#[fg=${fg}],#[fg=${fg_muted}]}} #I #{E:@win-icon} #W\
#{?window_zoomed_flag, #{@i-zoom},}#{?window_bell_flag, #{@i-bell},#{?window_activity_flag,#[fg=${bar_accent}] #{@i-activity},}} "
setw -g window-status-current-format "\
#[fg=${bar_soft}]#[bg=default]${rd_l}#[bg=${bar_soft}]#[fg=${bar_soft_fg}]#[bold]#I #{E:@win-icon} #W#{?window_zoomed_flag, #{@i-zoom},}\
#[nobold]#[fg=${bar_soft}]#[bg=default]${rd_r}"

# Sau tab: SYNC (gõ vào mọi pane!) = viên đặc đỏ như REC của statusline nvim
set -g @status-mode "#{?synchronize-panes,  #[fg=${error}]#[bg=default]${rd_l}#[bg=${error}]#[fg=${bg}]#[bold]#{@i-sync}SYNC#[nobold]#[fg=${error}]#[bg=default]${rd_r},}"

# Giữa: icon mờ + ngày mờ, giờ đậm (= đồng hồ waybar), nằm thẳng trên nền
set -g @status-centre "#[fg=${bar_icon}]#{@i-date}#[fg=${fg_muted}]%a %d.%m    \
#[fg=${bar_icon}]#{@i-time}#[fg=${bar_title}]#[bold]%H:%M#[nobold]"

# Phải: icon bar_icon + số bar_label (= thông tin statusline nvim), cách nhau bằng khoảng trắng, rồi viên host màu mode
#   (= khối vị trí). Quá ngưỡng (@cpu_high_thresh / @ram_high_thresh ở tmux.conf) => số đổi màu error
set -g @cpu_low_fg_color  "#[fg=${bar_label}]"
set -g @cpu_high_fg_color "#[fg=${error}]#[bold]"
set -g @ram_low_fg_color  "#[fg=${bar_label}]"
set -g @ram_high_fg_color "#[fg=${error}]#[bold]"
#   Cửa sổ hẹp: <100 cột ẩn cpu/mem, <70 cột ẩn luôn host
set -g status-right "#{?#{e|<:#{client_width},70},,\
#{?#{e|<:#{client_width},100},,\
#[fg=${bar_icon}]#{@i-cpu}#{cpu_fg_color}#{cpu_percentage}#[nobold]   \
#[fg=${bar_icon}]#{@i-mem}#{ram_fg_color}#{ram_percentage}#[nobold]  }\
#[fg=#{E:@mode-bg}]#[bg=default]${rd_l}#[bg=#{E:@mode-bg}]#[fg=${bg}]#[bold]#{@i-host}#h#[nobold]#[fg=#{E:@mode-bg}]#[bg=default]${rd_r}#[default]}"

# Pane: viền mảnh, pane active viền border_active; tiêu đề trên viền (chỉ khi >1 pane) = winbar nvim:
#   active = viên nhạt bar_soft · khác = viên bg_raised chữ mờ
set  -g pane-border-style        "fg=${bg_raised}"
set  -g pane-active-border-style "fg=${border_active}"
set  -g pane-border-format "#{?pane_active,\
#[fg=${bar_soft}]#[bg=default]${rd_l}#[bg=${bar_soft}]#[fg=${bar_soft_fg}]#[bold]#P #{E:@win-icon} #{pane_current_command}#[nobold]#[fg=${bar_soft}]#[bg=default]${rd_r},\
#[fg=${bg_raised}]#[bg=default]${rd_l}#[bg=${bg_raised}]#[fg=${fg_muted}]#P #{E:@win-icon} #{pane_current_command}#[fg=${bg_raised}]#[bg=default]${rd_r}}#[default]"

# Dòng lệnh / thông báo = float nvim (nền bg_float), prompt bar_accent
set  -g message-style            "bg=${bg_float},fg=${fg}"
set  -g message-command-style    "bg=${bg_float},fg=${bar_accent}"

# Copy mode: selection = Visual nvim, kết quả tìm = Search/CurSearch nvim
setw -g mode-style                    "bg=${bg_selection},fg=${fg}"
setw -g copy-mode-match-style         "bg=${bg_search_match},fg=${fg}"
setw -g copy-mode-current-match-style "bg=${bg_search_current},fg=${fg_search_current},bold"
setw -g copy-mode-mark-style          "bg=${error},fg=${bg}"
setw -gq copy-mode-position-style     "bg=${bg_float},fg=${fg}" # tmux >= 3.6 (-q: bản cũ bỏ qua, không báo lỗi)

# Popup / menu = float nvim: không viền nét (border-lines padded ở tmux.conf => viền = dải cùng nền float),
#   tiêu đề bar_accent, mục chọn = PmenuSel (bg_selected, đậm)
set  -g popup-style              "bg=${bg_float},fg=${fg}"
set  -g popup-border-style       "bg=${bg_float},fg=${bar_accent}"
set  -g menu-style               "bg=${bg_float},fg=${fg}"
set  -g menu-border-style        "bg=${bg_float},fg=${bar_accent}"
set  -g menu-selected-style      "bg=${bg_selected},fg=${fg_emphasis},bold"

set  -g display-panes-colour        "${fg_faint}"
set  -g display-panes-active-colour "${bar_accent}"
setw -g clock-mode-colour "${bar_accent}"

set -g @thumbs-bg-color      "${bg_float}"
set -g @thumbs-fg-color      "${green}"
set -g @thumbs-hint-bg-color "${yellow}"
set -g @thumbs-hint-fg-color "${bg}"
]==]

-- sway: viền cửa sổ focus = border_active (bar_accent dịu); tiêu đề (tab/stacked, floating) focus = viên nhạt bar_soft
-- chữ bar_soft_fg (= tab hiện tại của tmux, workspace waybar); còn lại = nền float / bg_raised chữ mờ.
-- Viền mảnh chỉ để biết cửa sổ nào focus (smart: 1 cửa sổ thì không viền).
local sway = [==[
# class                 border        bg            text          indicator     child_border
client.focused          ${bar_soft}       ${bar_soft}       ${bar_soft_fg}       ${border_active}       ${border_active}
client.focused_inactive ${bg_raised}       ${bg_raised}       ${fg}       ${fg_faint}       ${bg_raised}
client.unfocused        ${bg_float}       ${bg_float}       ${fg_muted}       ${bg_raised}       ${bg_raised}
client.urgent           ${error}       ${error}       ${bg}       ${error}       ${error}
client.placeholder      ${bg}       ${bg}       ${fg_muted}       ${bg}       ${bg}
client.background       ${bg}

# Nền desktop khi không có ảnh nền (ảnh nền ở sway/config đè lên nếu có)
output * bg ${bg} solid_color
]==]

-- swaylock: theme đang dùng (swaylock không có include => sinh thẳng ~/.config/swaylock/config). Ảnh nền mờ do
-- sway/lock.sh thêm. Vòng tròn giữa màn hình = float nvim: lõi bg_float hơi trong, vành border_active (= viền cửa sổ
-- focus); gõ phím = cung bar_accent, xoá = warn, đang kiểm tra = bar_accent, sai = error, Caps Lock = yellow.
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
key-hl-color=${bar_accent_hex}
bs-hl-color=${warn_hex}
caps-lock-key-hl-color=${yellow_hex}
caps-lock-bs-hl-color=${warn_hex}
inside-color=${bg_float_hex}d9
inside-clear-color=${bg_float_hex}d9
inside-caps-lock-color=${bg_float_hex}d9
inside-ver-color=${bg_float_hex}d9
inside-wrong-color=${bg_float_hex}d9
ring-color=${border_active_hex}
ring-clear-color=${warn_hex}
ring-caps-lock-color=${yellow_hex}
ring-ver-color=${bar_accent_hex}
ring-wrong-color=${error_hex}
text-color=${fg_hex}
text-clear-color=${warn_hex}
text-caps-lock-color=${yellow_hex}
text-ver-color=${bar_accent_hex}
text-wrong-color=${error_hex}
layout-bg-color=00000000
layout-border-color=00000000
layout-text-color=${fg_muted_hex}
]==]

-- waybar: chỉ @define-color, rule ở waybar/style.css (@import file này). Viên thuốc như statusline nvim: các "đảo" nền
-- bg_float bo góc; workspace hiện tại = viên nhạt (bar_accent pha vào nền đảo, chữ bar_soft_fg), mode = viên đặc;
-- còn lại chữ bar_label (icon mờ bằng alpha), đồng hồ bar_title.
local waybar = [==[
@define-color bg ${bg};
@define-color float ${bg_float};
@define-color raised ${bg_raised};
@define-color fg ${fg};
@define-color dim ${gray};
@define-color muted ${fg_muted};
@define-color faint ${fg_faint};
@define-color label ${bar_label};
@define-color title ${bar_title};
@define-color accent ${bar_accent};
@define-color soft_fg ${bar_soft_fg};
@define-color urgent ${error};
@define-color warn ${warn};
@define-color ok ${added};
@define-color mode ${prefix};
]==]

-- fuzzel: chỉ màu (RRGGBBAA, không có #), bố cục ở fuzzel/fuzzel.ini. Danh sách giống picker nvim / dòng chọn yazi:
--   nền NormalFloat (bg_float), không viền nét (fuzzel.ini: border width 0), mục chọn = PmenuSel (bg_selected, chữ fg_emphasis),
--   ký tự khớp = bar_accent như Blink (cả trong mục chọn), prompt = bar_accent, đếm/placeholder mờ.
local fuzzel = [==[
[colors]
background=${bg_float_hex}ff
text=${fg_hex}ff
prompt=${bar_accent_hex}ff
placeholder=${fg_faint_hex}ff
input=${fg_emphasis_hex}ff
match=${bar_accent_hex}ff
selection=${bg_selected_hex}ff
selection-text=${fg_emphasis_hex}ff
selection-match=${bar_accent_hex}ff
counter=${fg_faint_hex}ff
border=${bg_float_hex}ff
]==]

-- dunst: chỉ màu, bố cục ở dunst/dunstrc. Dunst không có include => chỉ sinh cho theme đang dùng
-- (dunstrc.d/colors.conf, drop-in đè lên dunstrc). Float nvim: nền bg_float, khung cùng màu nền (= không viền nét),
-- chỉ thông báo khẩn mới có khung đỏ. Thanh tiến trình = bar_accent.
local dunst = [==[
[global]
background = "${bg_float}"
foreground = "${fg}"
frame_color = "${bg_float}"
highlight = "${bar_accent}"

[urgency_low]
foreground = "${fg_muted}"
frame_color = "${bg_float}"

[urgency_critical]
frame_color = "${error}"
highlight = "${error}"
]==]

-- btop: sinh cho mọi palette (~/.config/btop/themes/<tên>.theme), btop.conf (do btop tự ghi, ngoài repo) trỏ color_theme tới theme đang dùng.
-- Hộp = viền mờ (border), chữ nổi = bar_accent, dòng chọn = PmenuSel, dải màu tải: xanh lá → vàng → đỏ như cpu/ram tmux.
local btop = [==[
theme[main_bg]="${bg}"
theme[main_fg]="${fg}"
theme[title]="${fg}"
theme[hi_fg]="${bar_accent}"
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
-- Viền = tmux (pane active border_active, còn lại bg_raised), tiêu đề/phím bar_accent, dòng chọn = PmenuSel nvim.
local lazygit = [==[
  # theme:begin
  theme:
    activeBorderColor: ["${border_active}", bold]
    inactiveBorderColor: ["${bg_raised}"]
    searchingActiveBorderColor: ["${yellow}", bold]
    optionsTextColor: ["${bar_accent}"]
    selectedLineBgColor: ["${bg_selected}"]
    inactiveViewSelectedLineBgColor: ["${bg_line}"]
    cherryPickedCommitFgColor: ["${bar_accent}"]
    cherryPickedCommitBgColor: ["${bg_raised}"]
    markedBaseCommitFgColor: ["${bar_accent}"]
    markedBaseCommitBgColor: ["${bg_raised}"]
    unstagedChangesColor: ["${removed}"]
    defaultFgColor: ["${fg}"]
  # theme:end
]==]

-- fzf: ~/.config/fzf/fzfrc cho theme đang dùng, nạp qua FZF_DEFAULT_OPTS_FILE (fzf >= 0.47).
-- Nền = nền terminal (-1), dòng chọn = PmenuSel, ký tự khớp/prompt = bar_accent như Blink/fuzzel.
local fzf = [==[
--color=fg:${fg},bg:-1,fg+:${fg_emphasis},bg+:${bg_selected},gutter:-1
--color=hl:${bar_accent}:bold,hl+:${bar_accent}:bold,query:${fg}
--color=info:${fg_muted},prompt:${bar_accent},pointer:${bar_accent},marker:${added},spinner:${yellow},header:${fg_muted}
--color=border:${bg_raised},label:${fg_muted},separator:${bg_raised},scrollbar:${bg_raised},preview-border:${bg_raised}
]==]

-- yazi: theme đang dùng. theme.toml đè lên theme-dark mặc định (phần không ghi giữ nguyên);
-- header/status kiểu viên thuốc chung với waybar/tmux vẽ ở yazi/init.lua, lấy màu từ plugins/palette.yazi (yazi_palette bên dưới).
-- Nền = nền terminal, dòng chọn = PmenuSel, viền chia cột = tmux (bg_raised). Popup của yazi không tô nền được =>
-- giữ viền nhưng mờ (border, không còn đỏ), ô nhập viền border_active; tiêu đề/phím/cwd = bar_accent.
local yazi = [==[
#:schema https://yazi-rs.github.io/schemas/theme.json

[mgr]
cwd = { fg = "${bar_accent}", bold = true }
find_keyword  = { fg = "${fg_search_current}", bg = "${bg_search_current}", bold = true }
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
progress_normal = { fg = "${bar_accent}", bg = "${bg_raised}" }
progress_error  = { fg = "${error}", bg = "${bg_raised}" }

[which]
mask            = { bg = "${bg_float}" }
border          = { fg = "${border}" }
cand            = { fg = "${bar_accent}", bold = true }
rest            = { fg = "${fg_muted}" }
desc            = { fg = "${fg}" }
separator_style = { fg = "${fg_faint}" }

[confirm]
border  = { fg = "${border}" }
title   = { fg = "${bar_accent}", bold = true }
btn_yes = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
btn_no  = { fg = "${fg_muted}" }

[spot]
border   = { fg = "${border}" }
title    = { fg = "${bar_accent}", bold = true }
tbl_col  = { fg = "${bar_accent}" }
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
title    = { fg = "${bar_accent}" }
value    = { fg = "${fg}" }
selected = { bg = "${bg_selection}" }

[cmp]
border   = { fg = "${border}" }
active   = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }
inactive = { fg = "${fg}" }

[tasks]
border  = { fg = "${border}" }
title   = { fg = "${bar_accent}", bold = true }
hovered = { fg = "${fg_emphasis}", bg = "${bg_selected}", bold = true }

[help]
border  = { fg = "${border}" }
chord   = { fg = "${bar_accent}" }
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

-- Màu cho yazi/init.lua (require("palette")): cùng vai trò màu với nvim statusline/waybar (bar_* = chip statusline)
local yazi_palette = [==[
return {
	bg = "${bg}",
	bg_raised = "${bg_raised}",
	fg = "${fg}",
	fg_muted = "${fg_muted}",
	fg_faint = "${fg_faint}",
	gray = "${gray}",
	accent = "${bar_accent}", -- màu nhấn UI chung (bar_accent: accent trừ khi trùng tông đỏ của error)
	soft = "${bar_soft}", -- viên nhạt của mục đang chọn (tab hiện tại)
	soft_fg = "${bar_soft_fg}",
	bg_float = "${bg_float}",
	bar_label = "${bar_label}",
	bar_icon = "${bar_icon}",
	bar_title = "${bar_title}",
	red = "${ansi9}",
	green = "${ansi10}",
	yellow = "${ansi11}",
	blue = "${blue}",
	mode_normal = "${mode_normal}",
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
@define-color t_accent ${bar_accent};
@define-color t_border ${bg_raised};
@define-color t_focus ${border_active};
@define-color t_error ${error};
@define-color t_warn ${warn};
]==]

local names = theme.list()

-- Biến cho template: màu đã giải của palette + glyph + <vai trò>_hex (màu không có dấu #: swaylock, fuzzel RRGGBBAA)
local function template_vars(c)
	return setmetatable({
		-- prefix khác màu mode Normal (palette có mode Normal cũng vàng)
		prefix = c.mode_normal == c.yellow and c.orange or c.yellow,
		-- Hai đầu viên (= util.ROUND của nvim): khối đặc góc vuông, tô màu = khối, nền = nền bar
		rd_l = "\u{2588}", -- đầu trái: khối đặc █ => mép vuông
		rd_r = "\u{2588}", -- đầu phải: khối đặc █ => mép vuông
	}, {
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
	local c = theme.colors(active)
	write(root .. "/dunst/dunstrc.d/colors.conf", header:format(active) .. fill(dunst, c))
	if vim.fn.executable("dunstctl") == 1 then
		vim.system({ "dunstctl", "reload" }):wait() -- không chạy => lỗi, bỏ qua (D-Bus tự bật dunst lần sau)
	end
	write(root .. "/fzf/fzfrc", header:format(active) .. fill(fzf, c))
	write(root .. "/yazi/theme.toml", header:format(active) .. fill(yazi, c)) -- yazi đang mở: thoát rồi mở lại
	write(root .. "/yazi/plugins/palette.yazi/main.lua", header:format(active):gsub("^#", "--") .. fill(yazi_palette, c))
	write(root .. "/swaylock/config", header:format(active) .. fill(swaylock, template_vars(c)))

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
