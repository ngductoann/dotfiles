-- Palette "everforest-light": gốc từ sainnhe/everforest (MIT), &background = "light", cấu hình mặc định.
-- Nguồn @ 85a86eb, chép nguyên văn (cặp { gui, cterm } như s:palette):
--   palette1, palette2 = everforest#get_palette() của autoload/everforest.vim (nhánh &background ==# 'light')
--   terminal = s:terminal của colors/everforest.vim (mục Terminal)
-- Highlight nvim = highlight gốc của everforest (lua/theme/groups/everforest.lua, đọc `palette`), group riêng của config
-- (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local background = "light" -- &background
local contrast = "hard" -- g:everforest_background (upstream mặc định "medium"): "hard" | "medium" | "soft"

local palette1 = {
	hard = {
		bg_dim = { "#f2efdf", "223" },
		bg0 = { "#fffbef", "230" },
		bg1 = { "#f8f5e4", "228" },
		bg2 = { "#f2efdf", "223" },
		bg3 = { "#edeada", "223" },
		bg4 = { "#e8e5d5", "223" },
		bg5 = { "#bec5b2", "223" },
		bg_visual = { "#f0f2d4", "194" },
		bg_red = { "#ffe7de", "217" },
		bg_yellow = { "#fef2d5", "226" },
		bg_green = { "#f3f5d9", "194" },
		bg_blue = { "#ecf5ed", "117" },
		bg_purple = { "#fceced", "189" },
	},
	medium = {
		bg_dim = { "#efebd4", "223" },
		bg0 = { "#fdf6e3", "230" },
		bg1 = { "#f4f0d9", "228" },
		bg2 = { "#efebd4", "223" },
		bg3 = { "#e6e2cc", "223" },
		bg4 = { "#e0dcc7", "223" },
		bg5 = { "#bdc3af", "223" },
		bg_visual = { "#eaedc8", "194" },
		bg_red = { "#fde3da", "217" },
		bg_yellow = { "#faedcd", "226" },
		bg_green = { "#f0f1d2", "194" },
		bg_blue = { "#e9f0e9", "117" },
		bg_purple = { "#fae8e2", "189" },
	},
	soft = {
		bg_dim = { "#e5dfc5", "223" },
		bg0 = { "#f3ead3", "230" },
		bg1 = { "#eae4ca", "228" },
		bg2 = { "#e5dfc5", "223" },
		bg3 = { "#ddd8be", "223" },
		bg4 = { "#d8d3ba", "223" },
		bg5 = { "#b9c0ab", "223" },
		bg_visual = { "#e1e4bd", "194" },
		bg_red = { "#fadbd0", "217" },
		bg_yellow = { "#f1e4c5", "226" },
		bg_green = { "#e5e6c5", "194" },
		bg_blue = { "#e1e7dd", "117" },
		bg_purple = { "#f1ddd4", "189" },
	},
}
local palette2 = {
	fg = { "#5c6a72", "242" },
	red = { "#f85552", "160" },
	orange = { "#f57d26", "116" },
	yellow = { "#dfa000", "136" },
	green = { "#8da101", "106" },
	aqua = { "#35a77c", "37" },
	blue = { "#3a94c5", "32" },
	purple = { "#df69ba", "162" },
	grey0 = { "#a6b0a0", "247" },
	grey1 = { "#939f91", "247" },
	grey2 = { "#829181", "247" },
	statusline1 = { "#93b259", "106" },
	statusline2 = { "#708089", "242" },
	statusline3 = { "#e66868", "160" },
	none = { "NONE", "NONE" },
}

-- extend(extend(palette1, palette2), colors_override)
local palette = vim.tbl_extend("force", palette1[contrast], palette2)

local terminal = {
	black = background == "dark" and palette.bg3 or palette.fg,
	red = palette.red,
	yellow = palette.yellow,
	green = palette.green,
	cyan = palette.aqua,
	blue = palette.blue,
	purple = palette.purple,
	white = background == "dark" and palette.fg or palette.bg3,
}

return {
	background = background,
	groups = "everforest",
	upstream = { palette = palette, background = background },

	-- Tên chung (lua/theme)
	bg = palette.bg0[1], -- Normal
	fg = palette.fg[1],
	fg_emphasis = palette.fg[1],
	fg_bright = palette.fg[1],
	fg_secondary = palette.grey2[1],
	fg_muted = palette.grey0[1],
	fg_faint = palette.bg5[1], -- LineNr
	comment = palette.grey1[1],
	gray = palette.grey0[1],
	red = palette.red[1],
	orange = palette.orange[1],
	yellow = palette.yellow[1],
	green = palette.green[1],
	cyan = palette.aqua[1],
	blue = palette.blue[1],
	purple = palette.purple[1],
	bg_raised = palette.bg2[1], -- StatusLine
	bg_line = palette.bg1[1], -- CursorLine
	bg_float = palette.bg2[1], -- NormalFloat (float_style = "bright")
	bg_selected = palette.bg4[1],
	bg_selection = palette.bg_visual[1], -- Visual
	-- Search = nền green, IncSearch/CurSearch = nền red (chữ bg0)
	cursearch = palette.green[1],
	bg_search_current = palette.red[1],
	fg_search_current = palette.bg0[1],

	-- 16 màu ANSI = s:terminal của everforest (8–15 lặp lại 0–7 như upstream)
	ansi0 = terminal.black[1],
	ansi1 = terminal.red[1],
	ansi2 = terminal.green[1],
	ansi3 = terminal.yellow[1],
	ansi4 = terminal.blue[1],
	ansi5 = terminal.purple[1],
	ansi6 = terminal.cyan[1],
	ansi7 = terminal.white[1],
	ansi8 = terminal.black[1],
	ansi9 = terminal.red[1],
	ansi10 = terminal.green[1],
	ansi11 = terminal.yellow[1],
	ansi12 = terminal.blue[1],
	ansi13 = terminal.purple[1],
	ansi14 = terminal.cyan[1],
	ansi15 = terminal.white[1],

	-- Vai trò: diagnostic theo DiagnosticError/Warn/Info/Hint, git theo Added/Changed/Removed của everforest
	accent = palette.green[1],
	error = palette.red[1],
	warn = palette.yellow[1],
	info = palette.blue[1],
	hint = palette.purple[1],
	added = palette.green[1],
	changed = palette.blue[1],
	removed = palette.red[1],
	-- Mode = nền MiniStatuslineMode* của everforest (số dòng, con trỏ, khối session tmux cùng màu)
	mode_normal = palette.statusline1[1],
	mode_insert = palette.statusline2[1],
	mode_visual = palette.statusline3[1],
	mode_replace = palette.orange[1],
	mode_command = palette.aqua[1],
	mode_other = palette.purple[1],
}
