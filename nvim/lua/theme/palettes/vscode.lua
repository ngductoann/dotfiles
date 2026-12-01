-- Palette "vscode": VS Code "2026 Dark" (extensions/theme-defaults/themes/2026-dark.json, kế thừa dark_modern.json).
-- Highlight nvim: cấu trúc của vscode.nvim (lua/theme/groups/dark_plus.lua) + syntax theo tokenColors của 2026 Dark
-- (lua/theme/groups/vscode.lua). Màu có alpha trong theme gốc đã pha sẵn lên nền nó nằm trên.
-- Phần dưới cùng ánh xạ sang tên chung của lua/theme (dùng cho terminal/tmux và group riêng của config).
return {
	background = "dark",

	-- Ô màu UI của vscode.nvim, giá trị từ "colors" của 2026 Dark; ô 2026 không có thì giữ giá trị vscode.nvim
	front = "#bbbebf", -- editor.foreground
	back = "#121314", -- editor.background
	tab_current = "#121314", -- tab.activeBackground
	tab_other = "#191a1b", -- tab.inactiveBackground
	tab_outside = "#191a1b", -- editorGroupHeader.tabsBackground
	left_dark = "#191a1b", -- statusBar / sideBar.background
	left_mid = "#2c2d2e", -- list.inactiveSelectionBackground
	left_light = "#313233", -- activityBar.activeBackground
	popup_front = "#bfbfbf", -- editorSuggestWidget.foreground
	popup_back = "#202122", -- editorSuggestWidget.background
	popup_highlight_blue = "#414243", -- editorSuggestWidget.selectedBackground #FFFFFF26
	popup_highlight_gray = "#192d37", -- editor.wordHighlightBackground #27678250
	split_dark = "#2a2b2c", -- editorGroup / widget.border
	cursor_dark_dark = "#242526", -- editor.lineHighlightBackground
	cursor_dark = "#121314", -- chữ dưới con trỏ
	cursor_light = "#bbbebf", -- editorCursor.foreground
	selection = "#245c73", -- editor.selectionBackground #276782dd
	line_number = "#858889", -- editorLineNumber.foreground
	diff_green_light = "#274129", -- diffEditor.insertedTextBackground #57ab5a4d
	diff_red_dark = "#2d1919", -- diffEditor.removedLineBackground #c93c3726
	diff_red_light = "#562f2d", -- diffEditor.removedTextBackground #f470674d
	search = "#1d3d4b", -- editor.findMatchHighlightBackground #27678280
	search_current = "#285c73", -- editor.findMatchBorder #3994BC (viền => nền, alpha 0x90)
	dim_highlight = "#1f3e4c", -- editorBracketMatch.background #3994BC55
	context_current = "#838485", -- editorIndentGuide.activeBackground1
	fold_background = "#202d39",
	suggestion = "#6a6a6a",
	medium_blue = "#48a0c7", -- list.highlightForeground
	ui_orange = "#f28b25",
	disabled_blue = "#729db3",
	violet = "#646695",
	dark_yellow = "#ffd602",
	-- Ô màu syntax của vscode.nvim (Dark+): syntax đã đặt lại theo 2026 Dark ở groups/vscode.lua, ở đây chỉ còn
	-- dùng cho UI (diagnostic, git sign, chip mode, icon) => giá trị = màu 2026 cùng sắc độ
	blue = "#569cd6",
	light_blue = "#79c0ff",
	accent_blue = "#79c0ff",
	blue_green = "#4ec9b0",
	green = "#72c892", -- editorGutter.addedBackground
	light_green = "#7ee787",
	yellow = "#e5ba7d", -- editorOverviewRuler.warningForeground
	yellow_orange = "#ff7b72", -- Dark+ dùng cho escape/Special: 2026 tô escape bằng màu này
	orange = "#ffa657",
	red = "#f48771", -- editorOverviewRuler.errorForeground
	light_red = "#ffa198",
	pink = "#d2a8ff",
	gray = "#8b949e",

	-- tokenColors của 2026 Dark (kiểu GitHub Dark, keyword lam #569cd6)
	token_comment = "#8b949e", -- comment
	token_keyword = "#569cd6", -- keyword, keyword.control, keyword.operator, storage
	token_string = "#a5d6ff", -- string, regexp, link
	token_constant = "#79c0ff", -- constant, variable.language, support, entity (attribute), heading, raw
	token_entity = "#ffa657", -- entity.name (type, class, namespace, label), list marker, changed
	token_function = "#d2a8ff", -- entity.name.function
	token_tag = "#7ee787", -- entity.name.tag, json key, quote, inserted
	token_text = "#c9d1d9", -- variable.other, variable.parameter, object member, bold/italic
	token_escape = "#ff7b72", -- constant.character (escape), punctuation.section.embedded
	token_invalid = "#ffa198", -- invalid, markup.deleted

	-- Tên chung (lua/theme)
	bg = "back",
	bg_menu = "popup_back",
	bg_cursorline = "cursor_dark_dark",
	bg_raised = "left_light",
	bg_visual = "selection",
	bg_search = "search",
	fg_faint = "#555555",
	fg_muted = "line_number",
	comment = "token_comment",
	fg_secondary = "#a8abac",
	fg = "front",
	fg_bright = "token_text",
	fg_emphasis = "#ededed", -- list.activeSelectionForeground
	cyan = "blue_green",
	purple = "pink",

	-- Vai trò cho terminal/tmux và group riêng của config
	accent = "#48a0c7", -- textLink.foreground
	cursearch = "#3994bc",
	warn = "yellow",
	info = "blue",
	hint = "blue",
	added = "green",
	changed = "yellow",
	mode_normal = "light_green",
	mode_insert = "light_blue",
	mode_visual = "pink",
	mode_replace = "yellow_orange",
	mode_command = "light_red",
}
