-- Palette "everforest": Everforest dark hard, đúng bảng màu gốc của sainnhe/everforest.
-- Tên màu = tên gốc; highlight nvim = bản gốc (lua/theme/groups/everforest.lua). Phần dưới cùng ánh xạ sang
-- tên chung của lua/theme (dùng cho terminal/tmux và group riêng của config).
return {
	background = "dark",

	bg_dim = "#1e2326",
	bg0 = "#272e33",
	bg1 = "#2e383c",
	bg2 = "#374145",
	bg3 = "#414b50",
	bg4 = "#495156",
	bg5 = "#4f5b58",
	bg_red = "#493b40",
	bg_yellow = "#45443c",
	bg_green = "#3c4841",
	bg_blue = "#384b55",
	bg_purple = "#463f48",
	bg_visual = "#4c3743",
	fg = "#d3c6aa",

	red = "#e67e80",
	yellow = "#dbbc7f",
	green = "#a7c080",
	blue = "#7fbbb3",
	purple = "#d699b6",
	aqua = "#83c092",
	orange = "#e69875",
	grey0 = "#7a8478",
	grey1 = "#859289",
	grey2 = "#9da9a0",
	statusline1 = "#a7c080",
	statusline2 = "#d3c6aa",
	statusline3 = "#e67e80",

	-- Tên chung (lua/theme)
	bg = "bg0",
	bg_menu = "bg_dim",
	bg_cursorline = "bg1",
	bg_raised = "bg2",
	bg_search = "bg_yellow",
	fg_faint = "bg4",
	fg_muted = "grey2",
	comment = "#929e94",
	gray = "grey2",
	fg_secondary = "grey2",
	fg_bright = "fg",
	fg_emphasis = "fg",
	cyan = "aqua",

	-- ANSI như everforest (đen = bg3, trắng = fg)
	ansi0 = "bg3",
	ansi8 = "bg3",
	ansi15 = "fg",

	-- Vai trò cho terminal/tmux và group riêng của config
	accent = "statusline1",
	warn = "yellow",
	hint = "purple",
	changed = "blue",
	mode_normal = "statusline1",
	mode_insert = "statusline2",
	mode_visual = "statusline3",
	mode_command = "aqua",
	mode_replace = "orange",
	mode_other = "purple",
}
