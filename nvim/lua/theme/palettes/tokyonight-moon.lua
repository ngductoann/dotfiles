-- Palette "tokyonight-moon": gốc từ folke/tokyonight.nvim (Apache-2.0), style = "moon", cấu hình mặc định.
-- Nguồn @ d8e9ca6, chép nguyên văn: palette = lua/tokyonight/colors/moon.lua
--   rồi colors.setup() (groups/tokyonight/colors.lua = lua/tokyonight/colors/init.lua) dựng ColorScheme: diff, bg_float,
--   bg_visual, error/warning/info/hint, terminal… như upstream.
-- Highlight nvim = highlight gốc của tokyonight.nvim (lua/theme/groups/tokyonight.lua, đọc `colors`), group riêng của
-- config (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local Util = require("theme.groups.tokyonight.util")

---@type Palette
local palette = {
	bg = "#222436",
	bg_dark = "#1e2030",
	bg_dark1 = "#191B29",
	bg_highlight = "#2f334d",
	blue = "#82aaff",
	blue0 = "#3e68d7",
	blue1 = "#65bcff",
	blue2 = "#0db9d7",
	blue5 = "#89ddff",
	blue6 = "#b4f9f8",
	blue7 = "#394b70",
	comment = "#636da6",
	cyan = "#86e1fc",
	dark3 = "#545c7e",
	dark5 = "#737aa2",
	fg = "#c8d3f5",
	fg_dark = "#828bb8",
	fg_gutter = "#3b4261",
	green = "#c3e88d",
	green1 = "#4fd6be",
	green2 = "#41a6b5",
	magenta = "#c099ff",
	magenta2 = "#ff007c",
	orange = "#ff966c",
	purple = "#fca7ea",
	red = "#ff757f",
	red1 = "#c53b53",
	teal = "#4fd6be",
	terminal_black = "#444a73",
	yellow = "#ffc777",
	git = {
		add = "#b8db87",
		change = "#7ca1f2",
		delete = "#e26a75",
	},
}

local colors, opts = require("theme.groups.tokyonight.colors").setup({ style = "moon" }, palette)

return {
	background = "dark",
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
