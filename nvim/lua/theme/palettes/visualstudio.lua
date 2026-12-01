-- Palette "visualstudio": Visual Studio 2022 Dark (nền #1e1e1e).
-- Highlight nvim: cấu trúc của vscode.nvim (lua/theme/groups/dark_plus.lua; Dark+ của VS Code bắt nguồn từ theme
-- dark của Visual Studio) + chỗ VS2022 tô khác Dark+ (lua/theme/groups/visualstudio.lua).
-- Ô màu theo tên của vscode.nvim, giá trị VS2022; ô VS2022 không có màu riêng thì giữ giá trị vscode.nvim.
-- Phần dưới cùng ánh xạ sang tên chung của lua/theme (dùng cho terminal/tmux và group riêng của config).
return {
	background = "dark",

	-- UI
	front = "#dcdcdc",
	back = "#1e1e1e",
	tab_current = "#1e1e1e",
	tab_other = "#2d2d30",
	tab_outside = "#252526",
	left_dark = "#252526",
	left_mid = "#2d2d30",
	left_light = "#3f3f46",
	popup_front = "#f1f1f1",
	popup_back = "#252526",
	popup_highlight_blue = "#264f78",
	popup_highlight_gray = "#343b41",
	split_dark = "#3f3f46",
	cursor_dark_dark = "#2a2a2a",
	cursor_dark = "#51504f",
	cursor_light = "#aeafad",
	selection = "#264f78",
	line_number = "#2b91af",
	diff_green_light = "#4b5632",
	diff_red_dark = "#4b1818",
	diff_red_light = "#6f1313",
	search = "#653306",
	search_current = "#515c6a",
	dim_highlight = "#51504f",
	context_current = "#707070",
	fold_background = "#202d39",
	suggestion = "#6a6a6a",
	medium_blue = "#18a2fe",
	ui_orange = "#f28b25",
	disabled_blue = "#729db3",
	violet = "#646695",
	dark_yellow = "#ffd602",

	-- Syntax (VS2022 Dark)
	blue = "#569cd6", -- keyword, tag
	light_blue = "#9cdcfe", -- biến cục bộ, tham số, attribute
	accent_blue = "#b8d7a3", -- hằng, enum member
	blue_green = "#4ec9b0", -- class, type
	green = "#57a64a", -- comment
	light_green = "#b5cea8", -- số
	yellow = "#dcdcaa", -- method, function
	yellow_orange = "#ffd68f", -- escape trong string
	orange = "#d69d85", -- string
	red = "#f44747",
	light_red = "#d16969", -- regex
	pink = "#d8a0df", -- control flow (if/for/return)
	gray = "#808080", -- dấu < > của tag
	-- Riêng VS2022 (không có ô trong vscode.nvim)
	preproc = "#9b9b9b",
	macro = "#beb7ff",
	interface = "#b8d7a3", -- interface, enum
	struct = "#86c691",
	operator = "#b4b4b4",
	doc_comment = "#608b4e",

	-- Tên chung (lua/theme)
	bg = "back",
	bg_menu = "popup_back",
	bg_cursorline = "cursor_dark_dark",
	bg_raised = "left_light",
	bg_visual = "selection",
	bg_search = "search",
	fg_faint = "#404040",
	fg_muted = "#929292",
	comment = "green",
	fg_secondary = "operator",
	fg = "front",
	fg_bright = "#e8e8e8",
	fg_emphasis = "popup_front",
	cyan = "blue_green",
	purple = "pink",

	-- Vai trò cho terminal/tmux và group riêng của config
	accent = "blue",
	cursearch = "#e8a33d",
	warn = "yellow",
	info = "blue",
	hint = "blue",
	changed = "yellow",
	mode_normal = "light_green",
	mode_insert = "light_blue",
	mode_visual = "pink",
	mode_replace = "yellow_orange",
	mode_command = "light_red",
}
