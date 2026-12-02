-- Palette "everforest-dark": gốc từ sainnhe/everforest (MIT), &background = "dark", cấu hình mặc định.
-- Nguồn @ 85a86eb, chép nguyên văn (cặp { gui, cterm } như s:palette):
--   palette1, palette2 = everforest#get_palette() của autoload/everforest.vim (nhánh &background ==# 'dark')
--   terminal = s:terminal của colors/everforest.vim (mục Terminal)
-- Highlight nvim = highlight gốc của everforest (lua/theme/groups/everforest.lua, đọc `palette`), group riêng của config
-- (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local background = "dark" -- &background
local contrast = "hard" -- g:everforest_background (upstream mặc định "medium"): "hard" | "medium" | "soft"

local palette1 = {
	hard = {
		bg_dim = { "#1e2326", "233" },
		bg0 = { "#272e33", "235" },
		bg1 = { "#2e383c", "236" },
		bg2 = { "#374145", "237" },
		bg3 = { "#414b50", "238" },
		bg4 = { "#495156", "239" },
		bg5 = { "#4f5b58", "240" },
		bg_visual = { "#4c3743", "52" },
		bg_red = { "#493b40", "52" },
		bg_yellow = { "#45443c", "136" },
		bg_green = { "#3c4841", "22" },
		bg_blue = { "#384b55", "17" },
		bg_purple = { "#463f48", "54" },
	},
	medium = {
		bg_dim = { "#232a2e", "233" },
		bg0 = { "#2d353b", "235" },
		bg1 = { "#343f44", "236" },
		bg2 = { "#3d484d", "237" },
		bg3 = { "#475258", "238" },
		bg4 = { "#4f585e", "239" },
		bg5 = { "#56635f", "240" },
		bg_visual = { "#543a48", "52" },
		bg_red = { "#514045", "52" },
		bg_yellow = { "#4d4c43", "136" },
		bg_green = { "#425047", "22" },
		bg_blue = { "#3a515d", "17" },
		bg_purple = { "#4a444e", "54" },
	},
	soft = {
		bg_dim = { "#293136", "233" },
		bg0 = { "#333c43", "235" },
		bg1 = { "#3a464c", "236" },
		bg2 = { "#434f55", "237" },
		bg3 = { "#4d5960", "238" },
		bg4 = { "#555f66", "239" },
		bg5 = { "#5d6b66", "240" },
		bg_visual = { "#5c3f4f", "52" },
		bg_red = { "#59464c", "52" },
		bg_yellow = { "#55544a", "136" },
		bg_green = { "#48584e", "22" },
		bg_blue = { "#3f5865", "17" },
		bg_purple = { "#4e4953", "54" },
	},
}
local palette2 = {
	fg = { "#d3c6aa", "223" },
	red = { "#e67e80", "167" },
	orange = { "#e69875", "208" },
	yellow = { "#dbbc7f", "214" },
	green = { "#a7c080", "142" },
	aqua = { "#83c092", "108" },
	blue = { "#7fbbb3", "109" },
	purple = { "#d699b6", "175" },
	grey0 = { "#7a8478", "243" },
	grey1 = { "#859289", "245" },
	grey2 = { "#9da9a0", "247" },
	statusline1 = { "#a7c080", "142" },
	statusline2 = { "#d3c6aa", "223" },
	statusline3 = { "#e67e80", "167" },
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
