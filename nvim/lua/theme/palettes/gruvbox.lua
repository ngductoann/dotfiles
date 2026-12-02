-- Palette "gruvbox": gốc từ ellisonleao/gruvbox.nvim (MIT), bản dark, contrast = "hard" (bg0 = dark0_hard).
-- Nguồn: lua/gruvbox.lua @ 48262cd. Chép nguyên văn từ get_colors():
--   palette = Gruvbox.palette · colors = color_groups.dark (bg0..bg4, fg0..fg4, red..orange, neutral_*, dark_*, gray)
--   rồi khối contrast (đổi bg0 và nền diff dark_* theo contrast)
-- Highlight nvim = highlight gốc của gruvbox.nvim (lua/theme/groups/gruvbox.lua, đọc `colors`), group riêng của
-- config (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local palette = {
	dark0_hard = "#1d2021",
	dark0 = "#282828",
	dark0_soft = "#32302f",
	dark1 = "#3c3836",
	dark2 = "#504945",
	dark3 = "#665c54",
	dark4 = "#7c6f64",
	light0_hard = "#f9f5d7",
	light0 = "#fbf1c7",
	light0_soft = "#f2e5bc",
	light1 = "#ebdbb2",
	light2 = "#d5c4a1",
	light3 = "#bdae93",
	light4 = "#a89984",
	bright_red = "#fb4934",
	bright_green = "#b8bb26",
	bright_yellow = "#fabd2f",
	bright_blue = "#83a598",
	bright_purple = "#d3869b",
	bright_aqua = "#8ec07c",
	bright_orange = "#fe8019",
	neutral_red = "#cc241d",
	neutral_green = "#98971a",
	neutral_yellow = "#d79921",
	neutral_blue = "#458588",
	neutral_purple = "#b16286",
	neutral_aqua = "#689d6a",
	neutral_orange = "#d65d0e",
	faded_red = "#9d0006",
	faded_green = "#79740e",
	faded_yellow = "#b57614",
	faded_blue = "#076678",
	faded_purple = "#8f3f71",
	faded_aqua = "#427b58",
	faded_orange = "#af3a03",
	dark_red_hard = "#792329",
	dark_red = "#722529",
	dark_red_soft = "#7b2c2f",
	light_red_hard = "#fc9690",
	light_red = "#fc9487",
	light_red_soft = "#f78b7f",
	dark_green_hard = "#5a633a",
	dark_green = "#62693e",
	dark_green_soft = "#686d43",
	light_green_hard = "#d3d6a5",
	light_green = "#d5d39b",
	light_green_soft = "#cecb94",
	dark_aqua_hard = "#3e4934",
	dark_aqua = "#49503b",
	dark_aqua_soft = "#525742",
	light_aqua_hard = "#e6e9c1",
	light_aqua = "#e8e5b5",
	light_aqua_soft = "#e1dbac",
	gray = "#928374",
}

local p = palette
local colors = {
	bg0 = p.dark0,
	bg1 = p.dark1,
	bg2 = p.dark2,
	bg3 = p.dark3,
	bg4 = p.dark4,
	fg0 = p.light0,
	fg1 = p.light1,
	fg2 = p.light2,
	fg3 = p.light3,
	fg4 = p.light4,
	red = p.bright_red,
	green = p.bright_green,
	yellow = p.bright_yellow,
	blue = p.bright_blue,
	purple = p.bright_purple,
	aqua = p.bright_aqua,
	orange = p.bright_orange,
	neutral_red = p.neutral_red,
	neutral_green = p.neutral_green,
	neutral_yellow = p.neutral_yellow,
	neutral_blue = p.neutral_blue,
	neutral_purple = p.neutral_purple,
	neutral_aqua = p.neutral_aqua,
	dark_red = p.dark_red,
	dark_green = p.dark_green,
	dark_aqua = p.dark_aqua,
	gray = p.gray,
}

local bg = "dark"
local contrast = "hard"
if contrast ~= nil and contrast ~= "" then
	colors.bg0 = p[bg .. "0_" .. contrast]
	colors.dark_red = p[bg .. "_red_" .. contrast]
	colors.dark_green = p[bg .. "_green_" .. contrast]
	colors.dark_aqua = p[bg .. "_aqua_" .. contrast]
end

return {
	background = "dark",
	groups = "gruvbox",
	upstream = { palette = palette, colors = colors },

	-- Tên chung (lua/theme)
	bg = colors.bg0,
	fg = colors.fg1, -- Normal
	fg_emphasis = colors.fg0,
	fg_bright = colors.fg0,
	fg_secondary = colors.fg2,
	fg_muted = colors.bg4, -- LineNr
	fg_faint = colors.bg3,
	comment = colors.gray,
	gray = colors.gray,
	red = colors.red,
	orange = colors.orange,
	yellow = colors.yellow,
	green = colors.green,
	cyan = colors.aqua,
	blue = colors.blue,
	purple = colors.purple,
	bg_raised = colors.bg1,
	bg_line = colors.bg1, -- CursorLine
	bg_float = colors.bg1, -- NormalFloat
	bg_selected = colors.bg2,
	bg_selection = colors.bg3, -- Visual
	-- Search = vàng đảo, IncSearch = cam đảo (chữ bg0)
	cursearch = colors.yellow,
	bg_search_current = colors.orange,
	fg_search_current = colors.bg0,

	-- 16 màu ANSI = term_colors của gruvbox.nvim
	ansi0 = colors.bg0,
	ansi1 = colors.neutral_red,
	ansi2 = colors.neutral_green,
	ansi3 = colors.neutral_yellow,
	ansi4 = colors.neutral_blue,
	ansi5 = colors.neutral_purple,
	ansi6 = colors.neutral_aqua,
	ansi7 = colors.fg4,
	ansi8 = colors.gray,
	ansi9 = colors.red,
	ansi10 = colors.green,
	ansi11 = colors.yellow,
	ansi12 = colors.blue,
	ansi13 = colors.purple,
	ansi14 = colors.aqua,
	ansi15 = colors.fg1,

	-- Vai trò: diagnostic/git theo gruvbox.nvim (DiagnosticWarn vàng, GitSignsChange aqua)
	accent = colors.yellow,
	error = colors.red,
	warn = colors.yellow,
	info = colors.blue,
	hint = colors.aqua,
	added = colors.green,
	changed = colors.aqua,
	removed = colors.red,
	-- Mode = nền MiniStatuslineMode* của gruvbox.nvim (số dòng, con trỏ, khối session tmux cùng màu)
	mode_normal = colors.fg1,
	mode_insert = colors.blue,
	mode_visual = colors.green,
	mode_replace = colors.red,
	mode_command = colors.yellow,
	mode_other = colors.aqua,
}
