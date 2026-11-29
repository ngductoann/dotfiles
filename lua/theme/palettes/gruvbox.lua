-- Palette "gruvbox": Gruvbox dark (contrast medium), đúng bảng màu gốc của gruvbox.nvim / morhetz/gruvbox.
-- Tên màu = tên gốc; highlight nvim = bản gốc (lua/theme/groups/gruvbox.lua). Phần dưới cùng ánh xạ sang
-- tên chung của lua/theme (dùng cho terminal/tmux và group riêng của config).
return {
	background = "dark",

	bg0 = "#282828",
	bg0_s = "#32302f",
	bg1 = "#3c3836",
	bg2 = "#504945",
	bg3 = "#665c54",
	bg4 = "#7c6f64",
	gray = "#928374",
	fg4 = "#a89984",
	fg3 = "#bdae93",
	fg2 = "#d5c4a1",
	fg1 = "#ebdbb2",
	fg0 = "#fbf1c7",

	-- Bright: syntax, ANSI 9–14
	red = "#fb4934",
	green = "#b8bb26",
	yellow = "#fabd2f",
	blue = "#83a598",
	purple = "#d3869b",
	aqua = "#8ec07c",
	orange = "#fe8019",
	-- Neutral: ANSI 1–6
	neutral_red = "#cc241d",
	neutral_green = "#98971a",
	neutral_yellow = "#d79921",
	neutral_blue = "#458588",
	neutral_purple = "#b16286",
	neutral_aqua = "#689d6a",
	-- Nền diff
	dark_red = "#722529",
	dark_green = "#62693e",
	dark_aqua = "#49503b",

	-- Tên chung (lua/theme)
	bg = "bg0",
	bg_menu = "bg0_s",
	bg_cursorline = "bg1",
	bg_raised = "bg2",
	bg_visual = "bg3",
	bg_search = "#5c4a1e", -- tmux/alacritty: kết quả tìm (gruvbox.nvim dùng reverse vàng)
	fg_faint = "bg3",
	fg_muted = "fg4",
	comment = "fg4",
	fg_secondary = "fg2",
	fg = "fg1",
	fg_bright = "fg0",
	fg_emphasis = "fg0",
	cyan = "aqua",

	-- ANSI như gruvbox.nvim (terminal_colors)
	ansi1 = "neutral_red",
	ansi2 = "neutral_green",
	ansi3 = "neutral_yellow",
	ansi4 = "neutral_blue",
	ansi5 = "neutral_purple",
	ansi6 = "neutral_aqua",
	ansi7 = "fg4",
	ansi15 = "fg1",

	-- Vai trò cho terminal/tmux và group riêng của config
	accent = "yellow",
	error = "#ff6455",
	warn = "yellow",
	hint = "aqua",
	changed = "orange",
	mode_normal = "fg1",
	mode_visual = "green",
	mode_replace = "error",
	mode_command = "yellow",
}
