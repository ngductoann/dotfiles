-- Sinh theme terminal + tmux từ palette Neovim (lua/theme/palettes/), một nguồn màu duy nhất:
--   alacritty/themes/<tên>.toml · ghostty/themes/<tên> · tmux/themes/<tên>.conf
-- Dùng:
--   nvim -l scripts/themes.lua          sinh lại file cho mọi palette (sau khi sửa palette)
--   nvim -l scripts/themes.lua <tên>    sinh lại + đổi theme cho nvim, alacritty, ghostty, tmux
-- Thường gọi qua scripts/link-dotfiles.sh [<tên>]: sinh + link file theme mới + đổi theme trong một lệnh.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(arg[0])))
vim.opt.rtp:prepend(root)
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

local header = "# Sinh từ lua/theme/palettes/%s.lua bởi scripts/themes.lua: đừng sửa tay, sửa palette rồi chạy lại.\n"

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

-- Bố cục status bar giải thích ở tmux/tmux.conf. Mode chỉ thể hiện bằng màu khối session + giờ:
--   mode_normal = bình thường · prefix = đang nhấn prefix · mode_visual = copy mode · mode_replace = sync panes
local tmux = [==[
set -g @mode-color "#{?client_prefix,${prefix},#{?pane_in_mode,${mode_visual},#{?synchronize-panes,${mode_replace},${mode_normal}}}}"

set -g status-style "bg=${bg},fg=${fg_secondary}"
set -g window-style        "bg=${bg_inactive}" # pane không active: cùng nền split không focus của nvim
set -g window-active-style "bg=${bg}"        # nền pane active = nền nvim

set -g status-left "#[bg=#{E:@mode-color},fg=${bg},bold] #S #[default] "

# cpu/ram: số màu theo tải (xám → vàng → đỏ)
set -g @cpu_low_fg_color    "#[fg=${gray}]"
set -g @cpu_medium_fg_color "#[fg=${yellow}]"
set -g @cpu_high_fg_color   "#[fg=${error}]"
set -g @ram_low_fg_color    "#[fg=${gray}]"
set -g @ram_medium_fg_color "#[fg=${yellow}]"
set -g @ram_high_fg_color   "#[fg=${error}]"
#   #[bg=..]#[fg=..] tách riêng: dấu phẩy trong #[...] nằm trong #{?...} sẽ bị hiểu là dấu phân cách điều kiện
#   Cửa sổ hẹp: <110 cột ẩn cpu/ram, <90 cột ẩn ngày, <70 cột ẩn host
set -g status-right "\
#{?#{e|<:#{client_width},110},,#[fg=${fg_muted}]cpu #{cpu_fg_color}#{cpu_percentage}  #[fg=${fg_muted}]ram #{ram_fg_color}#{ram_percentage}  }\
#{?#{e|<:#{client_width},90},,#[fg=${gray}]%a %d/%m  }\
#{?#{e|<:#{client_width},70},,#[bg=${bg_raised}]#[fg=${gray}] #h }\
#[bg=#{E:@mode-color},fg=${bg},bold] %H:%M "

# Cờ sau tên: + = có output mới · ! = bell · Z = zoom
set -g @win-flags "\
#{?window_zoomed_flag,#[fg=${accent}]#[nobold] Z,}\
#{?window_bell_flag,#[fg=${error}]#[bold] !,#{?window_activity_flag,#[fg=${yellow}]#[bold] +,}}"

setw -g window-status-format         "#[fg=${fg_muted},nobold] #I #W#{E:@win-flags} #[default]"
setw -g window-status-current-format "#[bg=${bg_raised},fg=${fg},bold] #I #W#{E:@win-flags} #[default]"

set  -g pane-border-style        "fg=${bg_raised}"
set  -g pane-active-border-style "fg=${accent}"
set  -g pane-border-format \
  "#{?pane_active,#[fg=${accent}]#[bold],#[fg=${fg_muted}]} #P #[nobold]#{pane_current_command} #[fg=${fg_muted}]#{b:pane_current_path} "

set  -g message-style            "bg=${bg_raised},fg=${fg}"
set  -g message-command-style    "bg=${bg_raised},fg=${accent}"

# Copy mode: selection = Visual nvim, kết quả tìm = Search/CurSearch nvim
setw -g mode-style                    "bg=${bg_selection},fg=${fg}"
setw -g copy-mode-match-style         "bg=${bg_search_match},fg=${fg}"
setw -g copy-mode-current-match-style "bg=${bg_search_current},fg=${fg_emphasis},bold"
setw -g copy-mode-mark-style          "bg=${error},fg=${bg}"
setw -g copy-mode-position-style      "bg=${bg_raised},fg=${fg}"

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

local names = {}
for file in vim.fs.dir(root .. "/lua/theme/palettes") do
	names[#names + 1] = file:match("^(.+)%.lua$")
end
table.sort(names)

for _, name in ipairs(names) do
	local c = theme.colors(name)
	local vars = setmetatable({
		-- prefix khác màu mode Normal (gruvbox: accent cũng vàng)
		prefix = c.mode_normal == c.yellow and c.orange or c.yellow,
	}, { __index = c })
	local h = header:format(name)
	write(("%s/alacritty/themes/%s.toml"):format(root, name), h .. fill(alacritty, vars))
	local palette = {}
	for i = 0, 15 do
		palette[i + 1] = ("palette = %d=%s"):format(i, c["ansi" .. i])
	end
	write(("%s/ghostty/themes/%s"):format(root, name), h .. fill(ghostty, vars) .. table.concat(palette, "\n") .. "\n")
	write(("%s/tmux/themes/%s.conf"):format(root, name), h .. fill(tmux, vars))
end
print("Đã sinh theme: " .. table.concat(names, ", "))

local use = arg[1]
if not use then
	return
end
if not vim.tbl_contains(names, use) then
	io.stderr:write(("Không có palette %q (có: %s)\n"):format(use, table.concat(names, ", ")))
	os.exit(1)
end

-- Đổi tên theme ở dòng chọn theme của từng config (mỗi file đúng một dòng khớp pattern)
for _, edit in ipairs({
	{ "init.lua", '(vim%.cmd%.colorscheme%(")[%w_-]+("%))' },
	{ "alacritty/alacritty.toml", '(import = %["~/%.config/alacritty/themes/)[%w_-]+(%.toml"%])' },
	{ "ghostty/config", "(\ntheme = )[%w_-]+(\n)" },
	{ "tmux/tmux.conf", "(source%-file ~/%.config/tmux/themes/)[%w_-]+(%.conf)" },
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
for _, sock in ipairs(vim.fn.glob(vim.fn.stdpath("run") .. "/nvim.*.0", false, true)) do
	pcall(function()
		local ch = vim.fn.sockconnect("pipe", sock, { rpc = true })
		vim.rpcrequest(ch, "nvim_command", "colorscheme " .. use)
		vim.fn.chanclose(ch)
	end)
end
print("Đã chuyển sang " .. use .. " (Ghostty: ctrl+shift+, để nạp lại config)")
