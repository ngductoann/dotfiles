-- Palette "catppuccin-frappe": gốc từ catppuccin/nvim (MIT), flavour = "frappe", cấu hình mặc định.
-- Nguồn @ edefef7, chép nguyên văn: palette = lua/catppuccin/palettes/frappe.lua (get_palette: không color_overrides,
--   kitty = false).
-- Highlight nvim = highlight gốc của catppuccin/nvim (lua/theme/groups/catppuccin.lua, đọc `palette` làm C), group riêng
-- của config (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local U = require("theme.groups.catppuccin.colors")

local palette = {
	rosewater = "#f2d5cf",
	flamingo = "#eebebe",
	pink = "#f4b8e4",
	mauve = "#ca9ee6",
	red = "#e78284",
	maroon = "#ea999c",
	peach = "#ef9f76",
	yellow = "#e5c890",
	green = "#a6d189",
	teal = "#81c8be",
	sky = "#99d1db",
	sapphire = "#85c1dc",
	blue = "#8caaee",
	lavender = "#babbf1",
	text = "#c6d0f5",
	subtext1 = "#b5bfe2",
	subtext0 = "#a5adce",
	overlay2 = "#949cbb",
	overlay1 = "#838ba7",
	overlay0 = "#737994",
	surface2 = "#626880",
	surface1 = "#51576d",
	surface0 = "#414559",
	base = "#303446",
	mantle = "#292c3c",
	crust = "#232634",
}

local C = palette
return {
	background = "dark",
	groups = "catppuccin",
	upstream = { flavour = "frappe", palette = palette },

	-- Tên chung (lua/theme)
	bg = C.base, -- Normal
	fg = C.text,
	fg_emphasis = C.text,
	fg_bright = C.text,
	fg_secondary = C.subtext1,
	fg_muted = C.overlay1,
	fg_faint = C.overlay0, -- NonText
	comment = C.overlay2,
	gray = C.overlay1,
	red = C.red,
	orange = C.peach,
	yellow = C.yellow,
	green = C.green,
	cyan = C.teal,
	blue = C.blue,
	purple = C.mauve,
	bg_raised = C.surface0,
	bg_line = U.darken(C.surface0, 0.64, C.base), -- CursorLine
	bg_float = C.mantle, -- NormalFloat
	bg_selected = C.surface0, -- PmenuSel
	bg_selection = C.surface1, -- Visual
	-- Search = nền sky pha 30% vào base, CurSearch = nền red chữ mantle
	cursearch = C.sky,
	bg_search_match = U.darken(C.sky, 0.30, C.base),
	bg_search_current = C.red,
	fg_search_current = C.mantle,

	-- 16 màu ANSI = groups/terminal.lua của catppuccin/nvim
	ansi0 = C.overlay0,
	ansi1 = C.red,
	ansi2 = C.green,
	ansi3 = C.yellow,
	ansi4 = C.blue,
	ansi5 = C.pink,
	ansi6 = C.sky,
	ansi7 = C.text,
	ansi8 = C.overlay1,
	ansi9 = C.red,
	ansi10 = C.green,
	ansi11 = C.yellow,
	ansi12 = C.blue,
	ansi13 = C.pink,
	ansi14 = C.sky,
	ansi15 = C.text,

	-- Vai trò: diagnostic theo groups/lsp.lua (red, yellow, sky, teal), git theo integration gitsigns
	accent = C.blue,
	error = C.red,
	warn = C.yellow,
	info = C.sky,
	hint = C.teal,
	added = C.green,
	changed = C.yellow,
	removed = C.red,
	-- Mode = nền MiniStatuslineMode* của catppuccin/nvim (số dòng, con trỏ, khối session tmux cùng màu)
	mode_normal = C.blue,
	mode_insert = C.green,
	mode_visual = C.mauve,
	mode_replace = C.red,
	mode_command = C.peach,
	mode_other = C.teal,
}
