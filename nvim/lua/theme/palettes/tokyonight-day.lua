-- Palette "tokyonight-day": gốc từ folke/tokyonight.nvim (Apache-2.0), style = "day", cấu hình mặc định.
-- Nguồn @ d8e9ca6, chép nguyên văn: storm = lua/tokyonight/colors/storm.lua,
--   night = lua/tokyonight/colors/night.lua, palette = lua/tokyonight/colors/day.lua (function: đảo màu bản night bằng
--   Util.invert; Util.mod("tokyonight.colors.night") => night() bên dưới)
--   rồi colors.setup() (groups/tokyonight/colors.lua = lua/tokyonight/colors/init.lua) dựng ColorScheme: diff, bg_float,
--   bg_visual, error/warning/info/hint, terminal… như upstream.
-- Highlight nvim = highlight gốc của tokyonight.nvim (lua/theme/groups/tokyonight.lua, đọc `colors`), group riêng của
-- config (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local Util = require("theme.groups.tokyonight.util")

---@type Palette
local storm = {
	bg = "#24283b",
	bg_dark = "#1f2335",
	bg_dark1 = "#1b1e2d",
	bg_highlight = "#292e42",
	blue = "#7aa2f7",
	blue0 = "#3d59a1",
	blue1 = "#2ac3de",
	blue2 = "#0db9d7",
	blue5 = "#89ddff",
	blue6 = "#b4f9f8",
	blue7 = "#394b70",
	comment = "#565f89",
	cyan = "#7dcfff",
	dark3 = "#545c7e",
	dark5 = "#737aa2",
	fg = "#c0caf5",
	fg_dark = "#a9b1d6",
	fg_gutter = "#3b4261",
	green = "#9ece6a",
	green1 = "#73daca",
	green2 = "#41a6b5",
	magenta = "#bb9af7",
	magenta2 = "#ff007c",
	orange = "#ff9e64",
	purple = "#9d7cd8",
	red = "#f7768e",
	red1 = "#db4b4b",
	teal = "#1abc9c",
	terminal_black = "#414868",
	yellow = "#e0af68",
	git = {
		add = "#449dab",
		change = "#6183bb",
		delete = "#914c54",
	},
}

local function night()
	local ret = vim.deepcopy(storm)

	return vim.tbl_deep_extend("force", ret, {
		bg = "#1a1b26",
		bg_dark = "#16161e",
		bg_dark1 = "#0C0E14",
	})
end

---@param opts tokyonight.Config
local palette = function(opts)
	local style = opts.light_style or "night"
	style = style == "day" and "night" or style

	local Util = require("theme.groups.tokyonight.util")

	---@type Palette
	local colors = vim.deepcopy(night()) -- Util.mod("tokyonight.colors." .. style), style = "night"

	---@type Palette

	Util.invert(colors)
	colors.bg_dark = Util.blend(colors.bg, 0.9, colors.fg)
	colors.bg_dark1 = Util.blend(colors.bg_dark, 0.9, colors.fg)
	return colors
end

local colors, opts = require("theme.groups.tokyonight.colors").setup({ style = "day" }, palette)

return {
	background = "light",
	groups = "tokyonight",
	upstream = { colors = colors, opts = opts },

	-- Tên chung (lua/theme)
	bg = colors.bg,
	fg = colors.fg,
	fg_emphasis = colors.fg,
	fg_bright = colors.fg,
	fg_secondary = colors.fg_dark,
	fg_muted = colors.dark5,
	fg_faint = colors.dark3, -- NonText
	comment = colors.comment,
	gray = colors.dark5,
	red = colors.red,
	orange = colors.orange,
	yellow = colors.yellow,
	green = colors.green,
	cyan = colors.cyan,
	blue = colors.blue,
	purple = colors.magenta,
	bg_raised = colors.bg_highlight,
	bg_line = colors.bg_highlight, -- CursorLine
	bg_float = colors.bg_float, -- NormalFloat
	bg_selected = Util.blend_bg(colors.fg_gutter, 0.8), -- PmenuSel
	bg_selection = colors.bg_visual, -- Visual
	-- Search = nền bg_search, IncSearch/CurSearch = nền orange chữ black
	cursearch = colors.orange,
	bg_search_match = colors.bg_search,
	bg_search_current = colors.orange,
	fg_search_current = colors.black,

	-- 16 màu ANSI = colors.terminal của tokyonight.nvim
	ansi0 = colors.terminal.black,
	ansi1 = colors.terminal.red,
	ansi2 = colors.terminal.green,
	ansi3 = colors.terminal.yellow,
	ansi4 = colors.terminal.blue,
	ansi5 = colors.terminal.magenta,
	ansi6 = colors.terminal.cyan,
	ansi7 = colors.terminal.white,
	ansi8 = colors.terminal.black_bright,
	ansi9 = colors.terminal.red_bright,
	ansi10 = colors.terminal.green_bright,
	ansi11 = colors.terminal.yellow_bright,
	ansi12 = colors.terminal.blue_bright,
	ansi13 = colors.terminal.magenta_bright,
	ansi14 = colors.terminal.cyan_bright,
	ansi15 = colors.terminal.white_bright,

	-- Vai trò: diagnostic = colors.error/warning/info/hint, git = colors.git (GitSigns*) của tokyonight.nvim
	accent = colors.blue,
	error = colors.error,
	warn = colors.warning,
	info = colors.info,
	hint = colors.hint,
	added = colors.git.add,
	changed = colors.git.change,
	removed = colors.git.delete,
	-- Mode = nền MiniStatuslineMode* của tokyonight.nvim (số dòng, con trỏ, khối session tmux cùng màu)
	mode_normal = colors.blue,
	mode_insert = colors.green,
	mode_visual = colors.magenta,
	mode_replace = colors.red,
	mode_command = colors.yellow,
	mode_other = colors.teal,
}
