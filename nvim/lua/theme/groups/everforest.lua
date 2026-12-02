-- Highlight gốc của sainnhe/everforest (MIT) @ 85a86eb: colors/everforest.vim dịch máy từng dòng sang Lua (thứ tự,
-- điều kiện, comment giữ nguyên): `call everforest#highlight(G, fg, bg, attr, sp)` => highlight(...),
-- `highlight! link A B` => link("A", "B"), `highlight clear G` => clear("G"), `s:palette.x` => palette.x,
-- `s:configuration.x` => configuration.x, `&background` => background của palette.
-- Bỏ (giữ thành comment "-- [vim]"): khởi tạo, màu terminal (lua/theme tự đặt terminal_color_0–15 từ ansi0–15 =
-- s:terminal, xem palettes/everforest-*.lua), biến g: cho plugin khác (YCM, LeaderF, fzf, vim-visual-multi, indentLine,
-- rainbow, limelight) và khối sinh after/syntax: better_performance = 0 => mọi khối syn_begin chạy ngay khi load (như ở đây).
-- Cấu hình = mặc định của everforest#get_configuration() (autoload/everforest.vim). Màu: `palette` của palettes/everforest-*.lua.
-- Đừng sửa tay: cập nhật bằng cách dịch lại từ upstream.

-- everforest#get_configuration() với mọi g:everforest_* chưa đặt
local configuration = {
	background = "medium",
	transparent_background = 0,
	dim_inactive_windows = 0,
	disable_italic_comment = 0,
	enable_italic = 0,
	cursor = "",
	sign_column_background = "none",
	spell_foreground = "none",
	ui_contrast = "low",
	show_eob = 1,
	float_style = "bright",
	pmenu_style = "bright",
	current_word = "grey background",
	inlay_hints_background = "none",
	lightline_disable_bold = 0,
	diagnostic_text_highlight = 0,
	diagnostic_line_highlight = 0,
	diagnostic_virtual_text = "grey",
	disable_terminal_colors = 0,
	better_performance = 0,
	colors_override = {},
}

return function(_, upstream)
	local palette, background = upstream.palette, upstream.background
	local groups = {}
	-- Tên group không phân biệt hoa/thường (javaScriptIdentifier = javascriptIdentifier): định nghĩa sau thắng như
	-- :highlight, giữ cách viết đầu tiên
	local names = {}
	local function set(group, spec)
		local key = group:lower()
		names[key] = names[key] or group
		groups[names[key]] = spec
	end
	local function has(feature) return vim.fn.has(feature) == 1 end
	-- everforest#highlight(group, fg, bg, [attr], [sp]) của autoload/everforest.vim (phần gui*)
	local function highlight(group, fg, bg, attr, sp)
		local spec = {}
		if fg[1] ~= "NONE" then
			spec.fg = fg[1]
		end
		if bg[1] ~= "NONE" then
			spec.bg = bg[1]
		end
		if sp and sp[1] ~= "NONE" then
			spec.sp = sp[1]
		end
		for a in (attr or "NONE"):gmatch("[^,]+") do
			if a ~= "NONE" then
				spec[a] = true
			end
		end
		set(group, spec)
	end
	local function link(from, to) set(from, { link = to }) end
	local function clear(group) set(group, {}) end

	-- [vim] " -----------------------------------------------------------------------------
	-- [vim] " Name:         Everforest
	-- [vim] " Description:  Comfortable & Pleasant Color Scheme for Vim
	-- [vim] " Author:       sainnhe <i@sainnhe.dev>
	-- [vim] " Website:      https://github.com/sainnhe/everforest
	-- [vim] " License:      MIT
	-- [vim] " -----------------------------------------------------------------------------

	-- [vim] " Initialization: {{{
	-- [vim] let s:configuration = everforest#get_configuration()
	-- [vim] let s:palette = everforest#get_palette(s:configuration.background, s:configuration.colors_override)
	-- [vim] let s:path = expand('<sfile>:p') " the path of this script
	-- [vim] let s:last_modified = 'Mon Jun  8 10:03:45 AM UTC 2026'
	-- [vim] let g:everforest_loaded_file_types = []

	-- [vim] if !(exists('g:colors_name') && g:colors_name ==# 'everforest' && s:configuration.better_performance)
	-- [vim]   highlight clear
	-- [vim]   if exists('syntax_on')
	-- [vim]     syntax reset
	-- [vim]   endif
	-- [vim] endif

	-- [vim] let g:colors_name = 'everforest'

	-- [vim] if !(has('termguicolors') && &termguicolors) && !has('gui_running') && &t_Co < 256
	-- [vim]   finish
	-- [vim] endif
	-- }}}
	-- Common Highlight Groups: {{{
	-- UI: {{{
	if configuration.transparent_background ~= 0 then
		highlight("Normal", palette.fg, palette.none)
		highlight("NormalNC", palette.fg, palette.none)
		highlight("Terminal", palette.fg, palette.none)
		if configuration.show_eob ~= 0 then
			highlight("EndOfBuffer", palette.bg4, palette.none)
		else
			highlight("EndOfBuffer", palette.bg0, palette.none)
		end
		if configuration.ui_contrast == "low" then
			highlight("FoldColumn", palette.bg5, palette.none)
		else
			highlight("FoldColumn", palette.grey0, palette.none)
		end
		highlight("Folded", palette.grey1, palette.none)
		highlight("SignColumn", palette.fg, palette.none)
		highlight("ToolbarLine", palette.fg, palette.none)
	else
		highlight("Normal", palette.fg, palette.bg0)
		if configuration.dim_inactive_windows ~= 0 then
			highlight("NormalNC", palette.fg, palette.bg_dim)
		else
			highlight("NormalNC", palette.fg, palette.bg0)
		end
		highlight("Terminal", palette.fg, palette.bg0)
		if configuration.show_eob ~= 0 then
			highlight("EndOfBuffer", palette.bg4, palette.none)
		else
			highlight("EndOfBuffer", palette.bg0, palette.none)
		end
		highlight("Folded", palette.grey1, palette.bg1)
		highlight("ToolbarLine", palette.fg, palette.bg2)
		if configuration.sign_column_background == "grey" or configuration.sign_column_background == "linenr" then
			highlight("SignColumn", palette.fg, palette.bg1)
			highlight("FoldColumn", palette.grey2, palette.bg1)
		else
			highlight("SignColumn", palette.fg, palette.none)
			if configuration.ui_contrast == "low" then
				highlight("FoldColumn", palette.bg5, palette.none)
			else
				highlight("FoldColumn", palette.grey0, palette.none)
			end
		end
	end
	if has("nvim") then
		highlight("IncSearch", palette.bg0, palette.red)
		highlight("Search", palette.bg0, palette.green)
	else
		highlight("IncSearch", palette.red, palette.bg0, "reverse")
		highlight("Search", palette.green, palette.bg0, "reverse")
	end
	link("CurSearch", "IncSearch")
	highlight("ColorColumn", palette.none, palette.bg1)
	if configuration.ui_contrast == "low" then
		highlight("Conceal", palette.bg5, palette.none)
	else
		highlight("Conceal", palette.grey0, palette.none)
	end
	if configuration.cursor == "auto" then
		highlight("Cursor", palette.none, palette.none, "reverse")
	elseif configuration.cursor ~= "" then
		highlight("Cursor", palette.bg0, palette[configuration.cursor])
	end
	link("vCursor", "Cursor")
	link("iCursor", "Cursor")
	link("lCursor", "Cursor")
	link("CursorIM", "Cursor")
	if vim.o.diff then
		highlight("CursorLine", palette.none, palette.none, "underline")
		highlight("CursorColumn", palette.none, palette.none, "bold")
	else
		highlight("CursorLine", palette.none, palette.bg1)
		highlight("CursorColumn", palette.none, palette.bg1)
	end
	if configuration.ui_contrast == "low" then
		if configuration.sign_column_background == "linenr" and not (configuration.transparent_background ~= 0) then
			highlight("LineNr", palette.bg5, palette.bg1)
			if vim.o.diff then
				highlight("CursorLineNr", palette.grey1, palette.bg1, "underline")
			elseif vim.o.relativenumber and not vim.o.cursorline then
				highlight("CursorLineNr", palette.grey1, palette.bg1)
			else
				highlight("CursorLineNr", palette.grey2, palette.bg1)
			end
		else
			highlight("LineNr", palette.bg5, palette.none)
			if vim.o.diff then
				highlight("CursorLineNr", palette.grey1, palette.none, "underline")
			elseif (vim.o.relativenumber and not vim.o.cursorline) or configuration.sign_column_background == "none" then
				highlight("CursorLineNr", palette.grey1, palette.none)
			else
				highlight("CursorLineNr", palette.grey1, palette.bg1)
			end
		end
	else
		if configuration.sign_column_background == "linenr" and not (configuration.transparent_background ~= 0) then
			highlight("LineNr", palette.grey0, palette.bg1)
			if vim.o.diff then
				highlight("CursorLineNr", palette.grey2, palette.none, "underline")
			elseif vim.o.relativenumber and not vim.o.cursorline then
				highlight("CursorLineNr", palette.grey2, palette.none)
			else
				highlight("CursorLineNr", palette.fg, palette.bg1)
			end
		else
			highlight("LineNr", palette.grey0, palette.none)
			if vim.o.diff then
				highlight("CursorLineNr", palette.grey2, palette.none, "underline")
			elseif (vim.o.relativenumber and not vim.o.cursorline) or configuration.sign_column_background == "none" then
				highlight("CursorLineNr", palette.grey2, palette.none)
			else
				highlight("CursorLineNr", palette.grey2, palette.bg1)
			end
		end
	end
	highlight("DiffAdd", palette.none, palette.bg_green)
	highlight("DiffChange", palette.none, palette.bg_blue)
	highlight("DiffDelete", palette.none, palette.bg_red)
	if has("nvim") then
		highlight("DiffText", palette.bg0, palette.blue)
	else
		highlight("DiffText", palette.blue, palette.bg0, "reverse")
	end
	highlight("Directory", palette.green, palette.none)
	highlight("ErrorMsg", palette.red, palette.none, "bold,underline")
	highlight("WarningMsg", palette.yellow, palette.none, "bold")
	link("OkMsg", "Green")
	highlight("ModeMsg", palette.fg, palette.none, "bold")
	highlight("MoreMsg", palette.yellow, palette.none, "bold")
	highlight("MatchParen", palette.none, palette.bg4)
	highlight("NonText", palette.bg4, palette.none)
	if has("nvim") then
		highlight("Whitespace", palette.bg4, palette.none)
		highlight("SpecialKey", palette.yellow, palette.none)
	else
		highlight("SpecialKey", palette.bg3, palette.none)
	end
	if configuration.pmenu_style == "dim" then
		highlight("Pmenu", palette.fg, palette.bg_dim)
		highlight("PmenuSbar", palette.none, palette.bg_dim)
		highlight("PmenuThumb", palette.none, palette.bg2)
		highlight("PmenuKind", palette.green, palette.bg_dim)
		highlight("PmenuExtra", palette.grey0, palette.bg_dim)
	elseif configuration.pmenu_style == "blend" then
		highlight("Pmenu", palette.fg, palette.bg0)
		highlight("PmenuSbar", palette.none, palette.bg0)
		highlight("PmenuThumb", palette.none, palette.bg4)
		highlight("PmenuKind", palette.green, palette.bg0)
		highlight("PmenuExtra", palette.grey1, palette.bg0)
	else
		highlight("Pmenu", palette.fg, palette.bg2)
		highlight("PmenuSbar", palette.none, palette.bg2)
		highlight("PmenuThumb", palette.none, palette.grey0)
		highlight("PmenuKind", palette.green, palette.bg2)
		highlight("PmenuExtra", palette.grey2, palette.bg2)
	end
	highlight("PmenuSel", palette.bg0, palette.statusline1)
	link("WildMenu", "PmenuSel")
	if configuration.float_style == "dim" then
		highlight("NormalFloat", palette.fg, palette.bg_dim)
		highlight("FloatBorder", palette.grey1, palette.bg_dim)
		highlight("FloatTitle", palette.fg, palette.bg0, "bold")
	elseif configuration.float_style == "blend" then
		if configuration.transparent_background ~= 0 then
			link("NormalFloat", "Normal")
			link("FloatBorder", "Grey")
			highlight("FloatTitle", palette.fg, palette.none, "bold")
		else
			highlight("NormalFloat", palette.fg, palette.bg0)
			highlight("FloatBorder", palette.grey1, palette.bg0)
			highlight("FloatTitle", palette.fg, palette.bg1, "bold")
		end
	else
		highlight("NormalFloat", palette.fg, palette.bg2)
		highlight("FloatBorder", palette.grey1, palette.bg2)
		highlight("FloatTitle", palette.fg, palette.bg4, "bold")
	end
	highlight("Question", palette.yellow, palette.none)
	if configuration.spell_foreground == "none" then
		highlight("SpellBad", palette.none, palette.none, "undercurl", palette.red)
		highlight("SpellCap", palette.none, palette.none, "undercurl", palette.blue)
		highlight("SpellLocal", palette.none, palette.none, "undercurl", palette.aqua)
		highlight("SpellRare", palette.none, palette.none, "undercurl", palette.purple)
	else
		highlight("SpellBad", palette.red, palette.none, "undercurl", palette.red)
		highlight("SpellCap", palette.blue, palette.none, "undercurl", palette.blue)
		highlight("SpellLocal", palette.aqua, palette.none, "undercurl", palette.aqua)
		highlight("SpellRare", palette.purple, palette.none, "undercurl", palette.purple)
	end
	if configuration.transparent_background == 2 then
		highlight("StatusLine", palette.grey1, palette.none)
		highlight("StatusLineTerm", palette.grey1, palette.none)
		highlight("StatusLineNC", palette.grey0, palette.none)
		highlight("StatusLineTermNC", palette.grey0, palette.none)
		highlight("TabLine", palette.grey2, palette.bg3)
		highlight("TabLineFill", palette.grey1, palette.none)
		highlight("TabLineSel", palette.bg0, palette.statusline1)
		if has("nvim") then
			highlight("WinBar", palette.grey1, palette.none, "bold")
			highlight("WinBarNC", palette.grey0, palette.none)
		end
	else
		highlight("StatusLine", palette.grey1, palette.bg2)
		highlight("StatusLineTerm", palette.grey1, palette.bg1)
		highlight("StatusLineNC", palette.grey1, palette.bg1)
		highlight("StatusLineTermNC", palette.grey1, palette.bg0)
		highlight("TabLine", palette.grey2, palette.bg3)
		highlight("TabLineFill", palette.grey1, palette.bg1)
		highlight("TabLineSel", palette.bg0, palette.statusline1)
		if has("nvim") then
			highlight("WinBar", palette.grey1, palette.bg2, "bold")
			highlight("WinBarNC", palette.grey1, palette.bg1)
		end
	end
	if configuration.dim_inactive_windows ~= 0 then
		highlight("VertSplit", palette.bg4, palette.bg_dim)
	else
		highlight("VertSplit", palette.bg4, palette.none)
	end
	link("WinSeparator", "VertSplit")
	highlight("Visual", palette.none, palette.bg_visual)
	highlight("VisualNOS", palette.none, palette.bg_visual)
	highlight("QuickFixLine", palette.purple, palette.none, "bold")
	highlight("Debug", palette.orange, palette.none)
	highlight("debugPC", palette.bg0, palette.green)
	highlight("debugBreakpoint", palette.bg0, palette.red)
	highlight("ToolbarButton", palette.bg0, palette.green)
	if has("nvim") then
		highlight("Substitute", palette.bg0, palette.yellow)
		if configuration.diagnostic_text_highlight ~= 0 then
			highlight("DiagnosticError", palette.red, palette.bg_red)
			highlight("DiagnosticUnderlineError", palette.none, palette.bg_red, "undercurl", palette.red)
			highlight("DiagnosticWarn", palette.yellow, palette.bg_yellow)
			highlight("DiagnosticUnderlineWarn", palette.none, palette.bg_yellow, "undercurl", palette.yellow)
			highlight("DiagnosticInfo", palette.blue, palette.bg_blue)
			highlight("DiagnosticUnderlineInfo", palette.none, palette.bg_blue, "undercurl", palette.blue)
			highlight("DiagnosticHint", palette.purple, palette.bg_purple)
			highlight("DiagnosticUnderlineHint", palette.none, palette.bg_purple, "undercurl", palette.purple)
			highlight("DiagnosticOk", palette.green, palette.bg_green)
			highlight("DiagnosticUnderlineOk", palette.none, palette.bg_green, "undercurl", palette.green)
		else
			highlight("DiagnosticError", palette.red, palette.none)
			highlight("DiagnosticUnderlineError", palette.none, palette.none, "undercurl", palette.red)
			highlight("DiagnosticWarn", palette.yellow, palette.none)
			highlight("DiagnosticUnderlineWarn", palette.none, palette.none, "undercurl", palette.yellow)
			highlight("DiagnosticInfo", palette.blue, palette.none)
			highlight("DiagnosticUnderlineInfo", palette.none, palette.none, "undercurl", palette.blue)
			highlight("DiagnosticHint", palette.purple, palette.none)
			highlight("DiagnosticUnderlineHint", palette.none, palette.none, "undercurl", palette.purple)
			highlight("DiagnosticOk", palette.green, palette.none)
			highlight("DiagnosticUnderlineOk", palette.none, palette.none, "undercurl", palette.green)
		end
		link("DiagnosticFloatingError", "ErrorFloat")
		link("DiagnosticFloatingWarn", "WarningFloat")
		link("DiagnosticFloatingInfo", "InfoFloat")
		link("DiagnosticFloatingHint", "HintFloat")
		link("DiagnosticFloatingOk", "OkFloat")
		link("DiagnosticVirtualTextError", "VirtualTextError")
		link("DiagnosticVirtualTextWarn", "VirtualTextWarning")
		link("DiagnosticVirtualTextInfo", "VirtualTextInfo")
		link("DiagnosticVirtualTextHint", "VirtualTextHint")
		link("DiagnosticVirtualTextOk", "VirtualTextOk")
		link("DiagnosticSignError", "RedSign")
		link("DiagnosticSignWarn", "YellowSign")
		link("DiagnosticSignInfo", "BlueSign")
		link("DiagnosticSignHint", "PurpleSign")
		link("DiagnosticSignOk", "GreenSign")
		link("LspDiagnosticsFloatingError", "DiagnosticFloatingError")
		link("LspDiagnosticsFloatingWarning", "DiagnosticFloatingWarn")
		link("LspDiagnosticsFloatingInformation", "DiagnosticFloatingInfo")
		link("LspDiagnosticsFloatingHint", "DiagnosticFloatingHint")
		link("LspDiagnosticsDefaultError", "DiagnosticError")
		link("LspDiagnosticsDefaultWarning", "DiagnosticWarn")
		link("LspDiagnosticsDefaultInformation", "DiagnosticInfo")
		link("LspDiagnosticsDefaultHint", "DiagnosticHint")
		link("LspDiagnosticsVirtualTextError", "DiagnosticVirtualTextError")
		link("LspDiagnosticsVirtualTextWarning", "DiagnosticVirtualTextWarn")
		link("LspDiagnosticsVirtualTextInformation", "DiagnosticVirtualTextInfo")
		link("LspDiagnosticsVirtualTextHint", "DiagnosticVirtualTextHint")
		link("LspDiagnosticsUnderlineError", "DiagnosticUnderlineError")
		link("LspDiagnosticsUnderlineWarning", "DiagnosticUnderlineWarn")
		link("LspDiagnosticsUnderlineInformation", "DiagnosticUnderlineInfo")
		link("LspDiagnosticsUnderlineHint", "DiagnosticUnderlineHint")
		link("LspDiagnosticsSignError", "DiagnosticSignError")
		link("LspDiagnosticsSignWarning", "DiagnosticSignWarn")
		link("LspDiagnosticsSignInformation", "DiagnosticSignInfo")
		link("LspDiagnosticsSignHint", "DiagnosticSignHint")
		link("LspReferenceText", "CurrentWord")
		link("LspReferenceRead", "CurrentWord")
		link("LspReferenceWrite", "CurrentWord")
		link("LspInlayHint", "InlayHints")
		link("LspCodeLens", "VirtualTextInfo")
		link("LspCodeLensSeparator", "VirtualTextHint")
		link("LspSignatureActiveParameter", "Search")
		link("TermCursor", "Cursor")
		link("healthError", "Red")
		link("healthSuccess", "Green")
		link("healthWarning", "Yellow")
	end
	-- }}}
	-- Syntax: {{{
	highlight("Boolean", palette.purple, palette.none)
	highlight("Number", palette.purple, palette.none)
	highlight("Float", palette.purple, palette.none)
	if configuration.enable_italic ~= 0 then
		highlight("PreProc", palette.purple, palette.none, "italic")
		highlight("PreCondit", palette.purple, palette.none, "italic")
		highlight("Include", palette.purple, palette.none, "italic")
		highlight("Define", palette.purple, palette.none, "italic")
		highlight("Conditional", palette.red, palette.none, "italic")
		highlight("Repeat", palette.red, palette.none, "italic")
		highlight("Keyword", palette.red, palette.none, "italic")
		highlight("Typedef", palette.red, palette.none, "italic")
		highlight("Exception", palette.red, palette.none, "italic")
		highlight("Statement", palette.red, palette.none, "italic")
	else
		highlight("PreProc", palette.purple, palette.none)
		highlight("PreCondit", palette.purple, palette.none)
		highlight("Include", palette.purple, palette.none)
		highlight("Define", palette.purple, palette.none)
		highlight("Conditional", palette.red, palette.none)
		highlight("Repeat", palette.red, palette.none)
		highlight("Keyword", palette.red, palette.none)
		highlight("Typedef", palette.red, palette.none)
		highlight("Exception", palette.red, palette.none)
		highlight("Statement", palette.red, palette.none)
	end
	highlight("Error", palette.red, palette.none)
	highlight("StorageClass", palette.orange, palette.none)
	highlight("Tag", palette.orange, palette.none)
	highlight("Label", palette.orange, palette.none)
	highlight("Structure", palette.orange, palette.none)
	highlight("Operator", palette.orange, palette.none)
	highlight("Title", palette.orange, palette.none, "bold")
	highlight("Special", palette.yellow, palette.none)
	highlight("SpecialChar", palette.yellow, palette.none)
	highlight("Type", palette.yellow, palette.none)
	highlight("Function", palette.green, palette.none)
	highlight("String", palette.green, palette.none)
	highlight("Character", palette.green, palette.none)
	highlight("Constant", palette.aqua, palette.none)
	highlight("Macro", palette.aqua, palette.none)
	highlight("Identifier", palette.blue, palette.none)
	highlight("Todo", palette.bg0, palette.blue, "bold")
	if configuration.disable_italic_comment ~= 0 then
		highlight("Comment", palette.grey1, palette.none)
		highlight("SpecialComment", palette.grey1, palette.none)
	else
		highlight("Comment", palette.grey1, palette.none, "italic")
		highlight("SpecialComment", palette.grey1, palette.none, "italic")
	end
	highlight("Delimiter", palette.fg, palette.none)
	highlight("Ignore", palette.grey1, palette.none)
	highlight("Underlined", palette.none, palette.none, "underline")
	-- }}}
	-- Predefined Highlight Groups: {{{
	highlight("Fg", palette.fg, palette.none)
	highlight("Grey", palette.grey1, palette.none)
	highlight("Red", palette.red, palette.none)
	highlight("Orange", palette.orange, palette.none)
	highlight("Yellow", palette.yellow, palette.none)
	highlight("Green", palette.green, palette.none)
	highlight("Aqua", palette.aqua, palette.none)
	highlight("Blue", palette.blue, palette.none)
	highlight("Purple", palette.purple, palette.none)
	if configuration.enable_italic ~= 0 then
		highlight("RedItalic", palette.red, palette.none, "italic")
		highlight("OrangeItalic", palette.orange, palette.none, "italic")
		highlight("YellowItalic", palette.yellow, palette.none, "italic")
		highlight("GreenItalic", palette.green, palette.none, "italic")
		highlight("AquaItalic", palette.aqua, palette.none, "italic")
		highlight("BlueItalic", palette.blue, palette.none, "italic")
		highlight("PurpleItalic", palette.purple, palette.none, "italic")
	else
		highlight("RedItalic", palette.red, palette.none)
		highlight("OrangeItalic", palette.orange, palette.none)
		highlight("YellowItalic", palette.yellow, palette.none)
		highlight("GreenItalic", palette.green, palette.none)
		highlight("AquaItalic", palette.aqua, palette.none)
		highlight("BlueItalic", palette.blue, palette.none)
		highlight("PurpleItalic", palette.purple, palette.none)
	end
	if (configuration.transparent_background ~= 0) or configuration.sign_column_background == "none" then
		highlight("RedSign", palette.red, palette.none)
		highlight("OrangeSign", palette.orange, palette.none)
		highlight("YellowSign", palette.yellow, palette.none)
		highlight("GreenSign", palette.green, palette.none)
		highlight("AquaSign", palette.aqua, palette.none)
		highlight("BlueSign", palette.blue, palette.none)
		highlight("PurpleSign", palette.purple, palette.none)
	else
		highlight("RedSign", palette.red, palette.bg1)
		highlight("OrangeSign", palette.orange, palette.bg1)
		highlight("YellowSign", palette.yellow, palette.bg1)
		highlight("GreenSign", palette.green, palette.bg1)
		highlight("AquaSign", palette.aqua, palette.bg1)
		highlight("BlueSign", palette.blue, palette.bg1)
		highlight("PurpleSign", palette.purple, palette.bg1)
	end
	link("Added", "Green")
	link("Removed", "Red")
	link("Changed", "Blue")
	if configuration.diagnostic_text_highlight ~= 0 then
		highlight("ErrorText", palette.none, palette.bg_red, "undercurl", palette.red)
		highlight("WarningText", palette.none, palette.bg_yellow, "undercurl", palette.yellow)
		highlight("InfoText", palette.none, palette.bg_blue, "undercurl", palette.blue)
		highlight("HintText", palette.none, palette.bg_purple, "undercurl", palette.purple)
	else
		highlight("ErrorText", palette.none, palette.none, "undercurl", palette.red)
		highlight("WarningText", palette.none, palette.none, "undercurl", palette.yellow)
		highlight("InfoText", palette.none, palette.none, "undercurl", palette.blue)
		highlight("HintText", palette.none, palette.none, "undercurl", palette.purple)
	end
	if configuration.diagnostic_line_highlight ~= 0 then
		highlight("ErrorLine", palette.none, palette.bg_red)
		highlight("WarningLine", palette.none, palette.bg_yellow)
		highlight("InfoLine", palette.none, palette.bg_blue)
		highlight("HintLine", palette.none, palette.bg_purple)
	else
		clear("ErrorLine")
		clear("WarningLine")
		clear("InfoLine")
		clear("HintLine")
	end
	if configuration.diagnostic_virtual_text == "grey" then
		link("VirtualTextWarning", "Grey")
		link("VirtualTextError", "Grey")
		link("VirtualTextInfo", "Grey")
		link("VirtualTextHint", "Grey")
		link("VirtualTextOk", "Grey")
	elseif configuration.diagnostic_virtual_text == "colored" then
		link("VirtualTextWarning", "Yellow")
		link("VirtualTextError", "Red")
		link("VirtualTextInfo", "Blue")
		link("VirtualTextHint", "Purple")
		link("VirtualTextOk", "Green")
	else
		highlight("VirtualTextWarning", palette.yellow, palette.bg_yellow)
		highlight("VirtualTextError", palette.red, palette.bg_red)
		highlight("VirtualTextInfo", palette.blue, palette.bg_blue)
		highlight("VirtualTextHint", palette.purple, palette.bg_purple)
		highlight("VirtualTextOk", palette.green, palette.bg_green)
	end
	highlight("ErrorFloat", palette.red, palette.none)
	highlight("WarningFloat", palette.yellow, palette.none)
	highlight("InfoFloat", palette.blue, palette.none)
	highlight("HintFloat", palette.purple, palette.none)
	highlight("OkFloat", palette.green, palette.none)
	if vim.o.diff then
		highlight("CurrentWord", palette.bg0, palette.green)
	elseif configuration.current_word == "grey background" then
		highlight("CurrentWord", palette.none, palette.bg2)
	elseif configuration.current_word == "high contrast background" then
		highlight("CurrentWord", palette.none, palette.bg3)
	else
		highlight("CurrentWord", palette.none, palette.none, configuration.current_word)
	end
	if configuration.inlay_hints_background == "none" then
		link("InlayHints", "LineNr")
	else
		highlight("InlayHints", palette.grey1, palette.bg_dim)
	end
	-- Define a color for each LSP item kind to create highlights for nvim-cmp, aerial.nvim, nvim-navic and coc.nvim
	local lsp_kind_color = {
		{ "Array", "Aqua" },
		{ "Boolean", "Aqua" },
		{ "Class", "Red" },
		{ "Class", "Yellow" },
		{ "Color", "Aqua" },
		{ "Constant", "Blue" },
		{ "Constructor", "Green" },
		{ "Default", "Aqua" },
		{ "Enum", "Yellow" },
		{ "EnumMember", "Purple" },
		{ "Event", "Orange" },
		{ "Field", "Green" },
		{ "File", "Green" },
		{ "Folder", "Aqua" },
		{ "Function", "Green" },
		{ "Interface", "Yellow" },
		{ "Key", "Red" },
		{ "Keyword", "Red" },
		{ "Method", "Green" },
		{ "Module", "Yellow" },
		{ "Namespace", "Purple" },
		{ "Null", "Aqua" },
		{ "Number", "Aqua" },
		{ "Object", "Aqua" },
		{ "Operator", "Orange" },
		{ "Package", "Purple" },
		{ "Property", "Blue" },
		{ "Reference", "Aqua" },
		{ "Snippet", "Aqua" },
		{ "String", "Aqua" },
		{ "Struct", "Yellow" },
		{ "Text", "Fg" },
		{ "TypeParameter", "Yellow" },
		{ "Unit", "Purple" },
		{ "Value", "Purple" },
		{ "Variable", "Blue" },
	}
	-- }}}
	-- }}}
	-- Terminal: {{{
	-- [vim] if ((has('termguicolors') && &termguicolors) || has('gui_running')) && !s:configuration.disable_terminal_colors
	-- [vim]   " Definition
	-- [vim]   let s:terminal = {
	-- [vim]         \ 'black':    &background ==# 'dark' ? s:palette.bg3 : s:palette.fg,
	-- [vim]         \ 'red':      s:palette.red,
	-- [vim]         \ 'yellow':   s:palette.yellow,
	-- [vim]         \ 'green':    s:palette.green,
	-- [vim]         \ 'cyan':     s:palette.aqua,
	-- [vim]         \ 'blue':     s:palette.blue,
	-- [vim]         \ 'purple':   s:palette.purple,
	-- [vim]         \ 'white':    &background ==# 'dark' ? s:palette.fg : s:palette.bg3,
	-- [vim]         \ }
	-- [vim]   " Implementation: {{{
	-- [vim]   if !has('nvim')
	-- [vim]     let g:terminal_ansi_colors = [s:terminal.black[0], s:terminal.red[0], s:terminal.green[0], s:terminal.yellow[0],
	-- [vim]           \ s:terminal.blue[0], s:terminal.purple[0], s:terminal.cyan[0], s:terminal.white[0], s:terminal.black[0], s:terminal.red[0],
	-- [vim]           \ s:terminal.green[0], s:terminal.yellow[0], s:terminal.blue[0], s:terminal.purple[0], s:terminal.cyan[0], s:terminal.white[0]]
	-- [vim]   else
	-- [vim]     let g:terminal_color_0 = s:terminal.black[0]
	-- [vim]     let g:terminal_color_1 = s:terminal.red[0]
	-- [vim]     let g:terminal_color_2 = s:terminal.green[0]
	-- [vim]     let g:terminal_color_3 = s:terminal.yellow[0]
	-- [vim]     let g:terminal_color_4 = s:terminal.blue[0]
	-- [vim]     let g:terminal_color_5 = s:terminal.purple[0]
	-- [vim]     let g:terminal_color_6 = s:terminal.cyan[0]
	-- [vim]     let g:terminal_color_7 = s:terminal.white[0]
	-- [vim]     let g:terminal_color_8 = s:terminal.black[0]
	-- [vim]     let g:terminal_color_9 = s:terminal.red[0]
	-- [vim]     let g:terminal_color_10 = s:terminal.green[0]
	-- [vim]     let g:terminal_color_11 = s:terminal.yellow[0]
	-- [vim]     let g:terminal_color_12 = s:terminal.blue[0]
	-- [vim]     let g:terminal_color_13 = s:terminal.purple[0]
	-- [vim]     let g:terminal_color_14 = s:terminal.cyan[0]
	-- [vim]     let g:terminal_color_15 = s:terminal.white[0]
	-- [vim]   endif
	-- [vim]   " }}}
	-- [vim] endif
	-- }}}
	-- Plugins: {{{
	-- nvim-treesitter/nvim-treesitter {{{
	highlight("TSStrong", palette.none, palette.none, "bold")
	highlight("TSEmphasis", palette.none, palette.none, "italic")
	highlight("TSUnderline", palette.none, palette.none, "underline")
	highlight("TSNote", palette.bg0, palette.green, "bold")
	highlight("TSWarning", palette.bg0, palette.yellow, "bold")
	highlight("TSDanger", palette.bg0, palette.red, "bold")
	link("TSAnnotation", "Purple")
	link("TSAttribute", "Purple")
	link("TSBoolean", "Purple")
	link("TSCharacter", "Aqua")
	link("TSCharacterSpecial", "SpecialChar")
	link("TSComment", "Comment")
	link("TSConditional", "Red")
	link("TSConstBuiltin", "PurpleItalic")
	link("TSConstMacro", "PurpleItalic")
	link("TSConstant", "Fg")
	link("TSConstructor", "Green")
	link("TSDebug", "Debug")
	link("TSDefine", "Define")
	link("TSEnvironment", "Macro")
	link("TSEnvironmentName", "Type")
	link("TSError", "Error")
	link("TSException", "Red")
	link("TSField", "Blue")
	link("TSFloat", "Purple")
	link("TSFuncBuiltin", "Green")
	link("TSFuncMacro", "Green")
	link("TSFunction", "Green")
	link("TSFunctionCall", "Green")
	link("TSInclude", "Red")
	link("TSKeyword", "Red")
	link("TSKeywordFunction", "Red")
	link("TSKeywordOperator", "Orange")
	link("TSKeywordReturn", "Red")
	link("TSLabel", "Orange")
	link("TSLiteral", "String")
	link("TSMath", "Blue")
	link("TSMethod", "Green")
	link("TSMethodCall", "Green")
	link("TSNamespace", "YellowItalic")
	link("TSNone", "Fg")
	link("TSNumber", "Purple")
	link("TSOperator", "Orange")
	link("TSParameter", "Fg")
	link("TSParameterReference", "Fg")
	link("TSPreProc", "PreProc")
	link("TSProperty", "Blue")
	link("TSPunctBracket", "Fg")
	link("TSPunctDelimiter", "Grey")
	link("TSPunctSpecial", "Blue")
	link("TSRepeat", "Red")
	link("TSStorageClass", "Orange")
	link("TSStorageClassLifetime", "Orange")
	link("TSStrike", "Grey")
	link("TSString", "Aqua")
	link("TSStringEscape", "Green")
	link("TSStringRegex", "Green")
	link("TSStringSpecial", "SpecialChar")
	link("TSSymbol", "Fg")
	link("TSTag", "Orange")
	link("TSTagAttribute", "Green")
	link("TSTagDelimiter", "Green")
	link("TSText", "Green")
	link("TSTextReference", "Constant")
	link("TSTitle", "Title")
	link("TSTodo", "Todo")
	link("TSType", "YellowItalic")
	link("TSTypeBuiltin", "YellowItalic")
	link("TSTypeDefinition", "YellowItalic")
	link("TSTypeQualifier", "Orange")
	highlight("TSURI", palette.blue, palette.none, "underline")
	link("TSVariable", "Fg")
	link("TSVariableBuiltin", "PurpleItalic")
	if has("nvim-0.8") then
		link("@annotation", "TSAnnotation")
		link("@attribute", "TSAttribute")
		link("@boolean", "TSBoolean")
		link("@character", "TSCharacter")
		link("@character.special", "TSCharacterSpecial")
		link("@comment", "TSComment")
		link("@comment.error", "TSDanger")
		link("@comment.note", "TSNote")
		link("@comment.todo", "TSTodo")
		link("@comment.warning", "TSWarning")
		link("@conceal", "Grey")
		link("@conditional", "TSConditional")
		link("@constant", "TSConstant")
		link("@constant.builtin", "TSConstBuiltin")
		link("@constant.macro", "TSConstMacro")
		link("@constructor", "TSConstructor")
		link("@debug", "TSDebug")
		link("@define", "TSDefine")
		link("@diff.delta", "diffChanged")
		link("@diff.minus", "diffRemoved")
		link("@diff.plus", "diffAdded")
		link("@error", "TSError") -- This has been removed from nvim-treesitter
		link("@exception", "TSException")
		link("@field", "TSField")
		link("@float", "TSFloat")
		link("@function", "TSFunction")
		link("@function.builtin", "TSFuncBuiltin")
		link("@function.call", "TSFunctionCall")
		link("@function.macro", "TSFuncMacro")
		link("@function.method", "TSMethod")
		link("@function.method.call", "TSMethodCall")
		link("@include", "TSInclude")
		link("@keyword", "TSKeyword")
		link("@keyword.conditional", "TSConditional")
		link("@keyword.debug", "TSDebug")
		link("@keyword.directive", "TSPreProc")
		link("@keyword.directive.define", "TSDefine")
		link("@keyword.exception", "TSException")
		link("@keyword.function", "TSKeywordFunction")
		link("@keyword.import", "TSInclude")
		link("@keyword.operator", "TSKeywordOperator")
		link("@keyword.repeat", "TSRepeat")
		link("@keyword.return", "TSKeywordReturn")
		link("@keyword.storage", "TSStorageClass")
		link("@label", "TSLabel")
		link("@markup.emphasis", "TSEmphasis")
		link("@markup.environment", "TSEnvironment")
		link("@markup.environment.name", "TSEnvironmentName")
		link("@markup.heading", "TSTitle")
		link("@markup.link", "TSTextReference")
		link("@markup.link.label", "TSStringSpecial")
		link("@markup.link.url", "TSURI")
		link("@markup.list", "TSPunctSpecial")
		link("@markup.list.checked", "Green")
		link("@markup.list.unchecked", "Ignore")
		link("@markup.math", "TSMath")
		link("@markup.note", "TSNote")
		link("@markup.quote", "Grey")
		link("@markup.raw", "TSLiteral")
		link("@markup.strike", "TSStrike")
		link("@markup.strong", "TSStrong")
		link("@markup.underline", "TSUnderline")
		link("@math", "TSMath")
		link("@method", "TSMethod")
		link("@method.call", "TSMethodCall")
		link("@module", "TSNamespace")
		link("@namespace", "TSNamespace")
		link("@none", "TSNone")
		link("@number", "TSNumber")
		link("@number.float", "TSFloat")
		link("@operator", "TSOperator")
		link("@parameter", "TSParameter")
		link("@parameter.reference", "TSParameterReference")
		link("@preproc", "TSPreProc")
		link("@property", "TSProperty")
		link("@punctuation.bracket", "TSPunctBracket")
		link("@punctuation.delimiter", "TSPunctDelimiter")
		link("@punctuation.special", "TSPunctSpecial")
		link("@repeat", "TSRepeat")
		link("@storageclass", "TSStorageClass")
		link("@storageclass.lifetime", "TSStorageClassLifetime")
		link("@strike", "TSStrike")
		link("@string", "TSString")
		link("@string.escape", "TSStringEscape")
		link("@string.regex", "TSStringRegex")
		link("@string.regexp", "TSStringRegex")
		link("@string.special", "TSStringSpecial")
		link("@string.special.symbol", "TSSymbol")
		link("@string.special.uri", "TSURI")
		link("@symbol", "TSSymbol")
		link("@tag", "TSTag")
		link("@tag.attribute", "TSTagAttribute")
		link("@tag.delimiter", "TSTagDelimiter")
		link("@text", "TSText")
		link("@text.danger", "TSDanger")
		link("@text.diff.add", "diffAdded")
		link("@text.diff.delete", "diffRemoved")
		link("@text.emphasis", "TSEmphasis")
		link("@text.environment", "TSEnvironment")
		link("@text.environment.name", "TSEnvironmentName")
		link("@text.literal", "TSLiteral")
		link("@text.math", "TSMath")
		link("@text.note", "TSNote")
		link("@text.reference", "TSTextReference")
		link("@text.strike", "TSStrike")
		link("@text.strong", "TSStrong")
		link("@text.title", "TSTitle")
		link("@text.todo", "TSTodo")
		link("@text.todo.checked", "Green")
		link("@text.todo.unchecked", "Ignore")
		link("@text.underline", "TSUnderline")
		link("@text.uri", "TSURI")
		link("@text.warning", "TSWarning")
		link("@todo", "TSTodo")
		link("@type", "TSType")
		link("@type.builtin", "TSTypeBuiltin")
		link("@type.definition", "TSTypeDefinition")
		link("@type.qualifier", "TSTypeQualifier")
		link("@uri", "TSURI")
		link("@variable", "TSVariable")
		link("@variable.builtin", "TSVariableBuiltin")
		link("@variable.member", "TSField")
		link("@variable.parameter", "TSParameter")
	end
	if has("nvim-0.9") then
		link("@lsp.type.class", "TSType")
		link("@lsp.type.comment", "TSComment")
		link("@lsp.type.decorator", "TSFunction")
		link("@lsp.type.enum", "TSType")
		link("@lsp.type.enumMember", "TSProperty")
		link("@lsp.type.events", "TSLabel")
		link("@lsp.type.function", "TSFunction")
		link("@lsp.type.interface", "TSType")
		link("@lsp.type.keyword", "TSKeyword")
		link("@lsp.type.macro", "TSConstMacro")
		link("@lsp.type.method", "TSMethod")
		link("@lsp.type.modifier", "TSTypeQualifier")
		link("@lsp.type.namespace", "TSNamespace")
		link("@lsp.type.number", "TSNumber")
		link("@lsp.type.operator", "TSOperator")
		link("@lsp.type.parameter", "TSParameter")
		link("@lsp.type.property", "TSProperty")
		link("@lsp.type.regexp", "TSStringRegex")
		link("@lsp.type.string", "TSString")
		link("@lsp.type.struct", "TSType")
		link("@lsp.type.type", "TSType")
		link("@lsp.type.typeParameter", "TSTypeDefinition")
		link("@lsp.type.variable", "TSVariable")
		highlight("DiagnosticUnnecessary", palette.grey1, palette.none)
		highlight("DiagnosticDeprecated", palette.none, palette.none, "strikethrough", palette.fg)
	end
	link("TSModuleInfoGood", "Green")
	link("TSModuleInfoBad", "Red")
	-- }}}
	-- nvim-treesitter/nvim-treesitter-context {{{
	highlight("TreesitterContext", palette.fg, palette.bg2)
	if
		(configuration.dim_inactive_windows ~= 0)
		and not (configuration.transparent_background ~= 0)
		and configuration.sign_column_background ~= "linenr"
	then
		if configuration.ui_contrast == "low" then
			highlight("TreesitterContextLineNumber", palette.bg5, palette.bg0)
		else
			highlight("TreesitterContextLineNumber", palette.grey0, palette.bg0)
		end
	end
	-- }}}
	-- github/copilot.vim {{{
	link("CopilotSuggestion", "Grey")
	-- }}}
	-- neoclide/coc.nvim {{{
	highlight("CocHoverRange", palette.none, palette.none, "bold,underline")
	highlight("CocSearch", palette.green, palette.none, "bold")
	highlight("CocPumSearch", palette.green, palette.none, "bold")
	highlight("CocMarkdownHeader", palette.orange, palette.none, "bold")
	highlight("CocMarkdownLink", palette.green, palette.none, "underline")
	link("CocMarkdownCode", "Green")
	link("CocPumShortcut", "Grey")
	link("CocPumVirtualText", "Grey")
	link("CocPumMenu", "Pmenu")
	link("CocMenuSel", "PmenuSel")
	link("CocDisabled", "Grey")
	link("CocSnippetVisual", "DiffAdd")
	link("CocInlayHint", "InlayHints")
	link("CocNotificationProgress", "Green")
	link("CocNotificationButton", "PmenuSel")
	link("CocSemClass", "TSType")
	link("CocSemEnum", "TSType")
	link("CocSemInterface", "TSType")
	link("CocSemStruct", "TSType")
	link("CocSemTypeParameter", "TSType")
	link("CocSemVariable", "TSVariable")
	link("CocSemEnumMember", "TSProperty")
	link("CocSemEvent", "TSLabel")
	link("CocSemModifier", "TSOperator")
	link("CocErrorFloat", "ErrorFloat")
	link("CocWarningFloat", "WarningFloat")
	link("CocInfoFloat", "InfoFloat")
	link("CocHintFloat", "HintFloat")
	link("CocFloating", "NormalFloat")
	link("CocFloatDividingLine", "Grey")
	link("CocErrorHighlight", "ErrorText")
	link("CocWarningHighlight", "WarningText")
	link("CocInfoHighlight", "InfoText")
	link("CocHintHighlight", "HintText")
	link("CocHighlightText", "CurrentWord")
	link("CocHoverRange", "CurrentWord")
	link("CocErrorSign", "RedSign")
	link("CocWarningSign", "YellowSign")
	link("CocInfoSign", "BlueSign")
	link("CocHintSign", "PurpleSign")
	link("CocWarningVirtualText", "VirtualTextWarning")
	link("CocErrorVirtualText", "VirtualTextError")
	link("CocInfoVirtualText", "VirtualTextInfo")
	link("CocHintVirtualText", "VirtualTextHint")
	link("CocErrorLine", "ErrorLine")
	link("CocWarningLine", "WarningLine")
	link("CocInfoLine", "InfoLine")
	link("CocHintLine", "HintLine")
	link("CocCodeLens", "Grey")
	link("CocFadeOut", "Grey")
	link("CocStrikeThrough", "Grey")
	link("CocListMode", "StatusLine")
	link("CocListPath", "StatusLine")
	link("CocSelectedText", "Orange")
	link("CocListsLine", "Fg")
	link("CocListsDesc", "Grey")
	link("HighlightedyankRegion", "Visual")
	link("CocGitAddedSign", "GreenSign")
	link("CocGitChangeRemovedSign", "PurpleSign")
	link("CocGitChangedSign", "BlueSign")
	link("CocGitRemovedSign", "RedSign")
	link("CocGitTopRemovedSign", "RedSign")
	link("CocInlineVirtualText", "Grey")
	-- }}}
	-- prabirshrestha/vim-lsp {{{
	link("LspErrorVirtualText", "VirtualTextError")
	link("LspWarningVirtualText", "VirtualTextWarning")
	link("LspInformationVirtualText", "VirtualTextInfo")
	link("LspHintVirtualText", "VirtualTextHint")
	link("LspErrorHighlight", "ErrorText")
	link("LspWarningHighlight", "WarningText")
	link("LspInformationHighlight", "InfoText")
	link("LspHintHighlight", "HintText")
	link("lspReference", "CurrentWord")
	link("lspInlayHintsType", "InlayHints")
	link("lspInlayHintsParameter", "InlayHints")
	link("LspSemanticType", "TSType")
	link("LspSemanticClass", "TSType")
	link("LspSemanticEnum", "TSType")
	link("LspSemanticInterface", "TSType")
	link("LspSemanticStruct", "TSType")
	link("LspSemanticTypeParameter", "TSType")
	link("LspSemanticParameter", "TSParameter")
	link("LspSemanticVariable", "TSVariable")
	link("LspSemanticProperty", "TSProperty")
	link("LspSemanticEnumMember", "TSProperty")
	link("LspSemanticEvents", "TSLabel")
	link("LspSemanticFunction", "TSFunction")
	link("LspSemanticMethod", "TSMethod")
	link("LspSemanticKeyword", "TSKeyword")
	link("LspSemanticModifier", "TSOperator")
	link("LspSemanticComment", "TSComment")
	link("LspSemanticString", "TSString")
	link("LspSemanticNumber", "TSNumber")
	link("LspSemanticRegexp", "TSStringRegex")
	link("LspSemanticOperator", "TSOperator")
	-- }}}
	-- yegappan/lsp {{{
	link("LspDiagInlineError", "ErrorText")
	link("LspDiagInlineWarning", "WarningText")
	link("LspDiagInlineInfo", "InfoText")
	link("LspDiagInlineHint", "HintText")
	link("LspDiagSignErrorText", "RedSign")
	link("LspDiagSignWarningText", "YellowSign")
	link("LspDiagSignInfoText", "BlueSign")
	link("LspDiagSignHintText", "PurpleSign")
	link("LspDiagVirtualTextError", "VirtualTextError")
	link("LspDiagVirtualTextWarning", "VirtualTextWarning")
	link("LspDiagVirtualTextInfo", "VirtualTextInfo")
	link("LspDiagVirtualTextHint", "VirtualTextHint")
	link("LspInlayHintsParam", "InlayHints")
	link("LspSigActiveParameter", "DiffAdd")
	-- }}}
	-- ycm-core/YouCompleteMe {{{
	link("YcmErrorSign", "RedSign")
	link("YcmWarningSign", "YellowSign")
	link("YcmErrorLine", "ErrorLine")
	link("YcmWarningLine", "WarningLine")
	link("YcmErrorSection", "ErrorText")
	link("YcmWarningSection", "WarningText")
	link("YcmInlayHint", "InlayHints")
	link("YcmErrorText", "VirtualTextError")
	link("YcmWarningText", "VirtualTextWarning")
	-- [vim] if !has('nvim') && has('textprop') && !exists('g:YCM_HIGHLIGHT_GROUP')
	-- [vim]   let g:YCM_HIGHLIGHT_GROUP = {
	-- [vim]         \ 'typeParameter': 'TSType',
	-- [vim]         \ 'parameter': 'TSParameter',
	-- [vim]         \ 'variable': 'TSVariable',
	-- [vim]         \ 'property': 'TSProperty',
	-- [vim]         \ 'enumMember': 'TSVariableBuiltin',
	-- [vim]         \ 'event': 'TSLabel',
	-- [vim]         \ 'member': 'TSVariable',
	-- [vim]         \ 'method': 'TSMethod',
	-- [vim]         \ 'class': 'TSType',
	-- [vim]         \ 'namespace': 'TSNamespace',
	-- [vim]         \ }
	-- [vim]   for tokenType in keys( g:YCM_HIGHLIGHT_GROUP )
	-- [vim]     try
	-- [vim]       call prop_type_add( 'YCM_HL_' . tokenType,
	-- [vim]             \ { 'highlight': g:YCM_HIGHLIGHT_GROUP[ tokenType ] } )
	-- [vim]     catch
	-- [vim]     endtry
	-- [vim]   endfor
	-- [vim] endif
	-- }}}
	-- dense-analysis/ale {{{
	link("ALEError", "ErrorText")
	link("ALEWarning", "WarningText")
	link("ALEInfo", "InfoText")
	link("ALEErrorSign", "RedSign")
	link("ALEWarningSign", "YellowSign")
	link("ALEInfoSign", "BlueSign")
	link("ALEErrorLine", "ErrorLine")
	link("ALEWarningLine", "WarningLine")
	link("ALEInfoLine", "InfoLine")
	link("ALEVirtualTextError", "VirtualTextError")
	link("ALEVirtualTextWarning", "VirtualTextWarning")
	link("ALEVirtualTextInfo", "VirtualTextInfo")
	link("ALEVirtualTextStyleError", "VirtualTextHint")
	link("ALEVirtualTextStyleWarning", "VirtualTextHint")
	-- }}}
	-- neomake/neomake {{{
	link("NeomakeError", "ErrorText")
	link("NeomakeWarning", "WarningText")
	link("NeomakeInfo", "InfoText")
	link("NeomakeMessage", "HintText")
	link("NeomakeErrorSign", "RedSign")
	link("NeomakeWarningSign", "YellowSign")
	link("NeomakeInfoSign", "BlueSign")
	link("NeomakeMessageSign", "AquaSign")
	link("NeomakeVirtualtextError", "VirtualTextError")
	link("NeomakeVirtualtextWarning", "VirtualTextWarning")
	link("NeomakeVirtualtextInfo", "VirtualTextInfo")
	link("NeomakeVirtualtextMessag", "VirtualTextHint")
	-- }}}
	-- vim-syntastic/syntastic {{{
	link("SyntasticError", "ErrorText")
	link("SyntasticWarning", "WarningText")
	link("SyntasticErrorSign", "RedSign")
	link("SyntasticWarningSign", "YellowSign")
	link("SyntasticErrorLine", "ErrorLine")
	link("SyntasticWarningLine", "WarningLine")
	-- }}}
	-- Yggdroot/LeaderF {{{
	-- [vim] if !exists('g:Lf_StlColorscheme')
	-- [vim]   let g:Lf_StlColorscheme = 'everforest'
	-- [vim] endif
	-- [vim] if !exists('g:Lf_PopupColorscheme')
	-- [vim]   let g:Lf_PopupColorscheme = 'everforest'
	-- [vim] endif
	highlight("Lf_hl_match", palette.green, palette.none, "bold")
	highlight("Lf_hl_match0", palette.green, palette.none, "bold")
	highlight("Lf_hl_match1", palette.aqua, palette.none, "bold")
	highlight("Lf_hl_match2", palette.blue, palette.none, "bold")
	highlight("Lf_hl_match3", palette.purple, palette.none, "bold")
	highlight("Lf_hl_match4", palette.orange, palette.none, "bold")
	highlight("Lf_hl_matchRefine", palette.red, palette.none, "bold")
	highlight("Lf_hl_popup_normalMode", palette.bg0, palette.red, "bold")
	highlight("Lf_hl_popup_inputMode", palette.bg0, palette.green, "bold")
	highlight("Lf_hl_popup_category", palette.fg, palette.bg4)
	highlight("Lf_hl_popup_nameOnlyMode", palette.fg, palette.bg3)
	highlight("Lf_hl_popup_fullPathMode", palette.fg, palette.bg3)
	highlight("Lf_hl_popup_fuzzyMode", palette.fg, palette.bg3)
	highlight("Lf_hl_popup_regexMode", palette.fg, palette.bg3)
	highlight("Lf_hl_popup_lineInfo", palette.yellow, palette.bg4)
	highlight("Lf_hl_popup_total", palette.bg0, palette.orange)
	highlight("Lf_hl_popup_cursor", palette.bg0, palette.green)
	link("Lf_hl_cursorline", "Fg")
	link("Lf_hl_selection", "DiffAdd")
	link("Lf_hl_rgHighlight", "Visual")
	link("Lf_hl_gtagsHighlight", "Visual")
	link("Lf_hl_popup_inputText", "Pmenu")
	link("Lf_hl_popup_window", "Pmenu")
	link("Lf_hl_popup_prompt", "Green")
	link("Lf_hl_popup_cwd", "Pmenu")
	link("Lf_hl_popup_blank", "Lf_hl_popup_window")
	link("Lf_hl_popup_spin", "Red")
	-- }}}
	-- liuchengxu/vim-clap {{{
	highlight("ClapSelected", palette.red, palette.none, "bold")
	highlight("ClapCurrentSelection", palette.none, palette.bg1, "bold")
	highlight("ClapSpinner", palette.orange, palette.bg2, "bold")
	highlight("ClapBlines", palette.fg, palette.none)
	highlight("ClapProviderId", palette.fg, palette.none, "bold")
	highlight("ClapMatches1", palette.red, palette.none, "bold")
	highlight("ClapMatches2", palette.orange, palette.none, "bold")
	highlight("ClapMatches3", palette.yellow, palette.none, "bold")
	highlight("ClapMatches4", palette.aqua, palette.none, "bold")
	highlight("ClapMatches5", palette.blue, palette.none, "bold")
	highlight("ClapMatches6", palette.purple, palette.none, "bold")
	highlight("ClapFuzzyMatches", palette.green, palette.none, "bold")
	highlight("ClapNoMatchesFound", palette.red, palette.none, "bold")
	link("ClapInput", "Pmenu")
	link("ClapDisplay", "Pmenu")
	link("ClapPreview", "Pmenu")
	link("ClapFuzzyMatches1", "ClapFuzzyMatches")
	link("ClapFuzzyMatches2", "ClapFuzzyMatches")
	link("ClapFuzzyMatches3", "ClapFuzzyMatches")
	link("ClapFuzzyMatches4", "ClapFuzzyMatches")
	link("ClapFuzzyMatches5", "ClapFuzzyMatches")
	link("ClapFuzzyMatches6", "ClapFuzzyMatches")
	link("ClapFuzzyMatches7", "ClapFuzzyMatches")
	link("ClapFuzzyMatches8", "ClapFuzzyMatches")
	link("ClapFuzzyMatches9", "ClapFuzzyMatches")
	link("ClapFuzzyMatches10", "ClapFuzzyMatches")
	link("ClapFuzzyMatches11", "ClapFuzzyMatches")
	link("ClapFuzzyMatches12", "ClapFuzzyMatches")
	link("ClapBlinesLineNr", "Grey")
	link("ClapProviderColon", "ClapBlines")
	link("ClapProviderAbout", "ClapBlines")
	link("ClapFile", "Fg")
	link("ClapSearchText", "ClapFuzzyMatches")
	-- }}}
	-- junegunn/fzf.vim {{{
	-- [vim] let g:fzf_colors = {
	-- [vim]       \ 'fg':      ['fg', 'Normal'],
	-- [vim]       \ 'bg':      ['bg', 'Normal'],
	-- [vim]       \ 'hl':      ['fg', 'Green'],
	-- [vim]       \ 'fg+':     ['fg', 'CursorLine', 'CursorColumn', 'Normal'],
	-- [vim]       \ 'bg+':     ['bg', 'CursorLine', 'CursorColumn'],
	-- [vim]       \ 'hl+':     ['fg', 'Aqua'],
	-- [vim]       \ 'info':    ['fg', 'Aqua'],
	-- [vim]       \ 'border':  ['fg', 'Grey'],
	-- [vim]       \ 'prompt':  ['fg', 'Orange'],
	-- [vim]       \ 'pointer': ['fg', 'Blue'],
	-- [vim]       \ 'marker':  ['fg', 'Yellow'],
	-- [vim]       \ 'spinner': ['fg', 'Yellow'],
	-- [vim]       \ 'header':  ['fg', 'Grey']
	-- [vim]       \ }
	-- }}}
	-- Shougo/denite.nvim {{{
	highlight("deniteMatchedChar", palette.green, palette.none, "bold")
	highlight("deniteMatchedRange", palette.green, palette.none, "bold,underline")
	highlight("deniteInput", palette.green, palette.bg3, "bold")
	highlight("deniteStatusLineNumber", palette.purple, palette.bg3)
	highlight("deniteStatusLinePath", palette.fg, palette.bg3)
	link("deniteSelectedLin", "Green")
	-- }}}
	-- kien/ctrlp.vim {{{
	highlight("CtrlPMatch", palette.green, palette.none, "bold")
	highlight("CtrlPPrtBase", palette.bg3, palette.none)
	highlight("CtrlPLinePre", palette.bg3, palette.none)
	highlight("CtrlPMode1", palette.blue, palette.bg3, "bold")
	highlight("CtrlPMode2", palette.bg0, palette.blue, "bold")
	highlight("CtrlPStats", palette.grey1, palette.bg3, "bold")
	link("CtrlPNoEntries", "Red")
	link("CtrlPPrtCursor", "Blue")
	-- }}}
	-- airblade/vim-gitgutter {{{
	link("GitGutterAdd", "GreenSign")
	link("GitGutterChange", "BlueSign")
	link("GitGutterDelete", "RedSign")
	link("GitGutterChangeDelete", "PurpleSign")
	link("GitGutterAddLine", "DiffAdd")
	link("GitGutterChangeLine", "DiffChange")
	link("GitGutterDeleteLine", "DiffDelete")
	link("GitGutterChangeDeleteLine", "DiffChange")
	link("GitGutterAddLineNr", "Green")
	link("GitGutterChangeLineNr", "Blue")
	link("GitGutterDeleteLineNr", "Red")
	link("GitGutterChangeDeleteLineNr", "Purple")
	-- }}}
	-- mhinz/vim-signify {{{
	link("SignifySignAdd", "GreenSign")
	link("SignifySignChange", "BlueSign")
	link("SignifySignDelete", "RedSign")
	link("SignifySignChangeDelete", "PurpleSign")
	link("SignifyLineAdd", "DiffAdd")
	link("SignifyLineChange", "DiffChange")
	link("SignifyLineChangeDelete", "DiffChange")
	link("SignifyLineDelete", "DiffDelete")
	-- }}}
	-- andymass/vim-matchup {{{
	highlight("MatchParenCur", palette.none, palette.none, "bold")
	highlight("MatchWord", palette.none, palette.none, "underline")
	highlight("MatchWordCur", palette.none, palette.none, "underline")
	-- }}}
	-- easymotion/vim-easymotion {{{
	link("EasyMotionTarget", "Search")
	link("EasyMotionShade", "Grey")
	-- }}}
	-- justinmk/vim-sneak {{{
	highlight("SneakLabelMask", palette.orange, palette.orange)
	link("Sneak", "Search")
	link("SneakLabel", "Search")
	link("SneakScope", "DiffText")
	-- }}}
	-- rhysd/clever-f.vim {{{
	link("CleverFDefaultLabel", "Search")
	-- }}}
	-- terryma/vim-multiple-cursors {{{
	link("multiple_cursors_cursor", "Cursor")
	link("multiple_cursors_visual", "Visual")
	-- }}}
	-- mg979/vim-visual-multi {{{
	highlight("VMCursor", palette.blue, palette.bg_blue)
	-- [vim] let g:VM_Mono_hl = 'VMCursor'
	-- [vim] let g:VM_Extend_hl = 'Visual'
	-- [vim] let g:VM_Cursor_hl = 'VMCursor'
	-- [vim] let g:VM_Insert_hl = 'VMCursor'
	-- }}}
	-- dominikduda/vim_current_word {{{
	link("CurrentWordTwins", "CurrentWord")
	-- }}}
	-- RRethy/vim-illuminate {{{
	link("illuminatedWord", "CurrentWord")
	link("IlluminatedWordText", "CurrentWord")
	link("IlluminatedWordRead", "CurrentWord")
	link("IlluminatedWordWrite", "CurrentWord")
	-- }}}
	-- itchyny/vim-cursorword {{{
	link("CursorWord0", "CurrentWord")
	link("CursorWord1", "CurrentWord")
	-- }}}
	-- Yggdroot/indentLine {{{
	-- [vim] if s:configuration.ui_contrast ==# 'low'
	-- [vim]   let g:indentLine_color_gui = s:palette.bg5[0]
	-- [vim]   let g:indentLine_color_term = s:palette.bg5[1]
	-- [vim] else
	-- [vim]   let g:indentLine_color_gui = s:palette.grey0[0]
	-- [vim]   let g:indentLine_color_term = s:palette.grey0[1]
	-- [vim] endif
	-- }}}
	-- nathanaelkane/vim-indent-guides {{{
	if (vim.g.indent_guides_auto_colors or 1) == 0 then
		highlight("IndentGuidesOdd", palette.bg0, palette.bg1)
		highlight("IndentGuidesEven", palette.bg0, palette.bg2)
	end
	-- }}}
	-- thiagoalessio/rainbow_levels.vim {{{
	link("RainbowLevel0", "Red")
	link("RainbowLevel1", "Orange")
	link("RainbowLevel2", "Yellow")
	link("RainbowLevel3", "Green")
	link("RainbowLevel4", "Aqua")
	link("RainbowLevel5", "Blue")
	link("RainbowLevel6", "Purple")
	link("RainbowLevel7", "Yellow")
	link("RainbowLevel8", "Green")
	-- }}}
	-- luochen1990/rainbow {{{
	-- [vim] if !exists('g:rbpt_colorpairs')
	-- [vim]   let g:rbpt_colorpairs = [['blue', s:palette.blue[0]], ['magenta', s:palette.purple[0]],
	-- [vim]         \ ['red', s:palette.red[0]], ['166', s:palette.orange[0]]]
	-- [vim] endif

	-- [vim] let g:rainbow_guifgs = [ s:palette.orange[0], s:palette.red[0], s:palette.purple[0], s:palette.blue[0] ]
	-- [vim] let g:rainbow_ctermfgs = [ '166', 'red', 'magenta', 'blue' ]

	-- [vim] if !exists('g:rainbow_conf')
	-- [vim]   let g:rainbow_conf = {}
	-- [vim] endif
	-- [vim] if !has_key(g:rainbow_conf, 'guifgs')
	-- [vim]   let g:rainbow_conf['guifgs'] = g:rainbow_guifgs
	-- [vim] endif
	-- [vim] if !has_key(g:rainbow_conf, 'ctermfgs')
	-- [vim]   let g:rainbow_conf['ctermfgs'] = g:rainbow_ctermfgs
	-- [vim] endif

	-- [vim] let g:niji_dark_colours = g:rbpt_colorpairs
	-- [vim] let g:niji_light_colours = g:rbpt_colorpairs
	-- }}}
	-- kshenoy/vim-signature {{{
	link("SignatureMarkText", "BlueSign")
	link("SignatureMarkerText", "PurpleSign")
	-- }}}
	-- ap/vim-buftabline {{{
	link("BufTabLineCurrent", "TabLineSel")
	link("BufTabLineActive", "TabLine")
	link("BufTabLineHidden", "TabLineFill")
	link("BufTabLineFill", "TabLineFill")
	-- }}}
	-- liuchengxu/vim-which-key {{{
	link("WhichKey", "Red")
	link("WhichKeySeperator", "Green")
	link("WhichKeyGroup", "Yellow")
	link("WhichKeyDesc", "Blue")
	-- }}}
	-- junegunn/limelight.vim {{{
	-- [vim] let g:limelight_conceal_ctermfg = s:palette.grey0[1]
	-- [vim] let g:limelight_conceal_guifg = s:palette.grey0[0]
	-- }}}
	-- unblevable/quick-scope {{{
	highlight("QuickScopePrimary", palette.aqua, palette.none, "underline")
	highlight("QuickScopeSecondary", palette.blue, palette.none, "underline")
	-- }}}
	-- APZelos/blamer.nvim {{{
	link("Blamer", "Grey")
	-- }}}
	-- cohama/agit.vim {{{
	link("agitTree", "Grey")
	link("agitDate", "Green")
	link("agitRemote", "Red")
	link("agitHead", "Orange")
	link("agitRef", "Aqua")
	link("agitTag", "Orange")
	link("agitStatFile", "Blue")
	link("agitStatRemoved", "Red")
	link("agitStatAdded", "Green")
	link("agitStatMessage", "Orange")
	link("agitDiffRemove", "Red")
	link("agitDiffAdd", "Green")
	link("agitDiffHeader", "Purple")
	-- }}}
	-- voldikss/vim-floaterm {{{
	link("FloatermBorder", "Grey")
	-- }}}
	-- MattesGroeger/vim-bookmarks {{{
	link("BookmarkSign", "BlueSign")
	link("BookmarkAnnotationSign", "GreenSign")
	link("BookmarkLine", "DiffChange")
	link("BookmarkAnnotationLine", "DiffAdd")
	-- }}}
	-- ggml-org/llama.vim {{{
	link("llama_hl_fim_hint", "Grey")
	link("llama_hl_fim_info", "InlayHints")
	link("llama_hl_inst_src", "Visual")
	link("llama_hl_inst_virt_proc", "Grey")
	link("llama_hl_inst_virt_gen", "Grey")
	link("llama_hl_inst_virt_ready", "Grey")
	-- }}}
	if has("nvim") then
		-- hrsh7th/nvim-cmp {{{
		highlight("CmpItemAbbrMatch", palette.green, palette.none, "bold")
		highlight("CmpItemAbbrMatchFuzzy", palette.green, palette.none, "bold")
		link("CmpItemAbbr", "Fg")
		link("CmpItemAbbrDeprecated", "Grey")
		link("CmpItemMenu", "Fg")
		link("CmpItemKind", "Yellow")
		for _, kind in ipairs(lsp_kind_color) do
			link("CmpItemKind" .. kind[1], kind[2])
		end
		-- }}}
		-- Saghen/blink.cmp {{{
		highlight("BlinkCmpLabelMatch", palette.green, palette.none, "bold")
		for _, kind in ipairs(lsp_kind_color) do
			link("BlinkCmpKind" .. kind[1], kind[2])
		end
		-- }}}
		-- SmiteshP/nvim-navic {{{
		link("NavicText", "Fg")
		link("NavicSeparator", "Grey")
		for _, kind in ipairs(lsp_kind_color) do
			link("NavicIcons" .. kind[1], kind[2])
		end
		-- }}}
		-- folke/trouble.nvim {{{
		link("TroubleText", "Fg")
		link("TroubleSource", "Grey")
		link("TroubleCode", "Grey")
		-- }}}
		-- nvim-telescope/telescope.nvim {{{
		highlight("TelescopeMatching", palette.green, palette.none, "bold")
		link("TelescopeBorder", "Grey")
		link("TelescopePromptPrefix", "Orange")
		link("TelescopeSelection", "DiffAdd")
		-- }}}
		-- ibhagwan/fzf-lua {{{
		link("FzfLuaBorder", "Grey")
		-- }}}
		-- folke/snacks.nvim {{{
		link("SnacksPicker", "Normal")
		link("SnacksPickerBorder", "Grey")
		link("SnacksPickerTitle", "Title")
		link("SnacksPickerFooter", "SnacksPickerTitle")
		link("SnacksPickerPrompt", "Orange")
		link("SnacksPickerInputCursorLine", "Normal")
		link("SnacksPickerListCursorLine", "DiffAdd")
		highlight("SnacksPickerMatch", palette.green, palette.none, "bold")
		link("SnacksPickerToggle", "CursorLine")
		link("SnacksPickerDir", "Comment")
		link("SnacksPickerBufFlags", "Grey")
		link("SnacksPickerSelected", "Aqua")
		link("SnacksPickerKeymapRhs", "Grey")
		-- }}}
		-- lewis6991/gitsigns.nvim {{{
		link("GitSignsAdd", "GreenSign")
		link("GitSignsChange", "BlueSign")
		link("GitSignsDelete", "RedSign")
		link("GitSignsAddNr", "Green")
		link("GitSignsChangeNr", "Blue")
		link("GitSignsDeleteNr", "Red")
		link("GitSignsAddLn", "DiffAdd")
		link("GitSignsChangeLn", "DiffChange")
		link("GitSignsDeleteLn", "DiffDelete")
		link("GitSignsCurrentLineBlame", "Grey")
		-- }}}
		-- phaazon/hop.nvim {{{
		highlight("HopNextKey", palette.orange, palette.none, "bold")
		highlight("HopNextKey1", palette.green, palette.none, "bold")
		link("HopNextKey2", "Green")
		link("HopUnmatched", "Grey")
		-- }}}
		-- lukas-reineke/indent-blankline.nvim {{{
		highlight("IblScope", palette.grey1, palette.none, "nocombine")
		highlight("IblIndent", palette.bg4, palette.none, "nocombine")
		highlight("IndentBlanklineContextStart", palette.none, palette.bg2)
		link("IndentBlanklineContextChar", "IblScope")
		link("IndentBlanklineChar", "IblIndent")
		link("IndentBlanklineSpaceChar", "IndentBlanklineChar")
		link("IndentBlanklineSpaceCharBlankline", "IndentBlanklineChar")
		-- }}}
		-- HiPhish/rainbow-delimiters.nvim {{{
		link("RainbowDelimiterRed", "Red")
		link("RainbowDelimiterOrange", "Orange")
		link("RainbowDelimiterYellow", "Yellow")
		link("RainbowDelimiterGreen", "Green")
		link("RainbowDelimiterCyan", "Aqua")
		link("RainbowDelimiterBlue", "Blue")
		link("RainbowDelimiterViolet", "Purple")
		-- }}}
		-- romgrk/barbar.nvim {{{
		highlight("BufferCurrent", palette.fg, palette.bg0)
		highlight("BufferCurrentIndex", palette.fg, palette.bg0)
		highlight("BufferCurrentMod", palette.blue, palette.bg0)
		highlight("BufferCurrentTarget", palette.red, palette.bg0, "bold")
		highlight("BufferCurrentSign", palette.statusline1, palette.bg0)
		highlight("BufferCurrentADDED", palette.green, palette.bg0)
		highlight("BufferCurrentDELETED", palette.red, palette.bg0)
		highlight("BufferCurrentCHANGED", palette.blue, palette.bg0)
		highlight("BufferVisible", palette.fg, palette.bg_dim)
		highlight("BufferVisibleIndex", palette.fg, palette.bg_dim)
		highlight("BufferVisibleMod", palette.blue, palette.bg_dim)
		highlight("BufferVisibleSign", palette.statusline1, palette.bg_dim)
		highlight("BufferVisibleTarget", palette.yellow, palette.bg_dim, "bold")
		highlight("BufferInactive", palette.grey1, palette.bg_dim)
		highlight("BufferInactiveIndex", palette.grey1, palette.bg_dim)
		highlight("BufferInactiveMod", palette.grey1, palette.bg_dim)
		highlight("BufferInactiveTarget", palette.yellow, palette.bg_dim, "bold")
		highlight("BufferInactiveSign", palette.grey0, palette.bg_dim)
		link("BufferInactiveADDED", "BufferInactiveSign")
		link("BufferInactiveDELETED", "BufferInactiveSign")
		link("BufferInactiveCHANGED", "BufferInactiveSign")
		highlight("BufferTabpages", palette.grey1, palette.bg_dim, "bold")
		highlight("BufferTabpagesSep", palette.grey0, palette.bg_dim, "bold")
		highlight("BufferTabpageFill", palette.bg_dim, palette.bg_dim)
		-- }}}
		-- rcarriga/nvim-notify {{{
		highlight("NotifyBackground", palette.none, palette.bg0)
		link("NotifyERRORBorder", "Red")
		link("NotifyWARNBorder", "Yellow")
		link("NotifyINFOBorder", "Green")
		link("NotifyDEBUGBorder", "Grey")
		link("NotifyTRACEBorder", "Purple")
		link("NotifyERRORIcon", "Red")
		link("NotifyWARNIcon", "Yellow")
		link("NotifyINFOIcon", "Green")
		link("NotifyDEBUGIcon", "Grey")
		link("NotifyTRACEIcon", "Purple")
		link("NotifyERRORTitle", "Red")
		link("NotifyWARNTitle", "Yellow")
		link("NotifyINFOTitle", "Green")
		link("NotifyDEBUGTitle", "Grey")
		link("NotifyTRACETitle", "Purple")
		-- }}}
		-- rcarriga/nvim-dap-ui {{{
		highlight("DapUIModifiedValue", palette.blue, palette.none, "bold")
		highlight("DapUIBreakpointsCurrentLine", palette.blue, palette.none, "bold")
		highlight("DapUIPlayPause", palette.green, palette.bg2)
		highlight("DapUIRestart", palette.green, palette.bg2)
		highlight("DapUIStop", palette.red, palette.bg2)
		highlight("DapUIUnavailable", palette.grey1, palette.bg2)
		highlight("DapUIStepOver", palette.blue, palette.bg2)
		highlight("DapUIStepInto", palette.blue, palette.bg2)
		highlight("DapUIStepBack", palette.blue, palette.bg2)
		highlight("DapUIStepOut", palette.blue, palette.bg2)
		link("DapUIScope", "Blue")
		link("DapUIType", "Purple")
		link("DapUIDecoration", "Blue")
		link("DapUIThread", "Green")
		link("DapUIStoppedThread", "Blue")
		link("DapUISource", "Purple")
		link("DapUILineNumber", "Blue")
		link("DapUIFloatBorder", "Blue")
		link("DapUIWatchesEmpty", "Red")
		link("DapUIWatchesValue", "Green")
		link("DapUIWatchesError", "Red")
		link("DapUIBreakpointsPath", "Blue")
		link("DapUIBreakpointsInfo", "Green")
		-- }}}
		-- glepnir/lspsaga.nvim {{{
		highlight("LspFloatWinBorder", palette.bg0, palette.bg0)
		highlight("LspSagaDiagnosticHeader", palette.orange, palette.none, "bold")
		highlight("LspSagaCodeActionTitle", palette.purple, palette.none, "bold")
		highlight("DefinitionPreviewTitle", palette.blue, palette.none, "bold")
		link("LspSagaDiagnosticError", "Red")
		link("LspSagaDiagnosticWarn", "Yellow")
		link("LspSagaDiagnosticInfo", "Blue")
		link("LspSagaDiagnosticHint", "Purple")
		link("LspSagaErrorTrunCateLine", "LspSagaDiagnosticError")
		link("LspSagaWarnTrunCateLine", "LspSagaDiagnosticWarn")
		link("LspSagaInfoTrunCateLine", "LspSagaDiagnosticInfo")
		link("LspSagaHintTrunCateLine", "LspSagaDiagnosticHint")
		link("LspSagaDiagnosticSource", "Orange")
		link("LspSagaDiagnosticBorder", "Orange")
		link("LspSagaRenameBorder", "Purple")
		link("LspSagaRenamePromptPrefix", "Blue")
		link("LspSagaCodeActionBorder", "Purple")
		link("LspSagaCodeActionTruncateLine", "Purple")
		link("LspSagaCodeActionContent", "Green")
		link("LspSagaHoverBorder", "Green")
		link("LspSagaDocTruncateLine", "Green")
		link("LspSagaSignatureHelpBorder", "Green")
		link("LspSagaShTruncateLine", "Green")
		link("LspSagaDefPreviewBorder", "Blue")
		link("DefinitionIcon", "Blue")
		link("LspLinesDiagBorder", "Yellow")
		link("LineDiagTuncateLine", "Yellow")
		link("LspSagaAutoPreview", "Green")
		link("LspSagaFinderSelection", "Fg")
		link("DiagnosticWarning", "DiagnosticWarn")
		link("DiagnosticInformation", "DiagnosticInfo")
		link("ReferencesCount", "Grey")
		link("DefinitionCount", "Grey")
		link("TargetFileName", "Grey")
		-- }}}
		-- b0o/incline.nvim {{{
		highlight("InclineNormalNC", palette.grey1, palette.bg2)
		-- }}}
		-- echasnovski/mini.nvim {{{
		highlight("MiniAnimateCursor", palette.none, palette.none, "reverse,nocombine")
		if configuration.float_style == "dim" then
			highlight("MiniFilesTitle", palette.grey0, palette.bg0)
		elseif configuration.float_style == "blend" then
			if configuration.transparent_background ~= 0 then
				link("MiniFilesTitle", "Grey")
			else
				highlight("MiniFilesTitle", palette.grey1, palette.bg1)
			end
		else
			highlight("MiniFilesTitle", palette.grey2, palette.bg4)
		end
		highlight("MiniHipatternsFixme", palette.bg0, palette.red, "bold")
		highlight("MiniHipatternsHack", palette.bg0, palette.yellow, "bold")
		highlight("MiniHipatternsNote", palette.bg0, palette.blue, "bold")
		highlight("MiniHipatternsTodo", palette.bg0, palette.green, "bold")
		highlight("MiniIconsAzure", palette.blue, palette.none)
		highlight("MiniIconsBlue", palette.blue, palette.none)
		highlight("MiniIconsCyan", palette.aqua, palette.none)
		highlight("MiniIconsGreen", palette.green, palette.none)
		highlight("MiniIconsGrey", palette.grey2, palette.none)
		highlight("MiniIconsOrange", palette.orange, palette.none)
		highlight("MiniIconsPurple", palette.purple, palette.none)
		highlight("MiniIconsRed", palette.red, palette.none)
		highlight("MiniIconsYellow", palette.yellow, palette.none)
		highlight("MiniIndentscopePrefix", palette.none, palette.none, "nocombine")
		highlight("MiniJump2dSpot", palette.orange, palette.none, "bold,nocombine")
		highlight("MiniJump2dSpotAhead", palette.aqua, palette.none, "nocombine")
		highlight("MiniJump2dSpotUnique", palette.yellow, palette.none, "bold,nocombine")
		link("MiniPickPrompt", "NormalFloat")
		if configuration.float_style == "dim" then
			highlight("MiniPickPromptPrefix", palette.orange, palette.bg_dim)
			highlight("MiniPickPromptCaret", palette.blue, palette.bg_dim)
			highlight("MiniInputCaret", palette.blue, palette.bg_dim)
			highlight("MiniInputAdded", palette.green, palette.bg_dim)
			highlight("MiniInputHint", palette.grey1, palette.bg_dim)
			highlight("MiniInputSpecial", palette.orange, palette.bg_dim)
			highlight("MiniInputHide", palette.yellow, palette.bg0, "bold")
		elseif configuration.float_style == "blend" then
			if configuration.transparent_background ~= 0 then
				link("MiniPickPromptPrefix", "Orange")
				link("MiniPickPromptCaret", "Blue")
				link("MiniInputCaret", "Blue")
				link("MiniInputAdded", "Green")
				link("MiniInputHint", "Grey")
				link("MiniInputSpecial", "Orange")
				highlight("MiniInputHide", palette.yellow, palette.none, "bold")
			else
				highlight("MiniPickPromptPrefix", palette.orange, palette.bg0)
				highlight("MiniPickPromptCaret", palette.blue, palette.bg0)
				highlight("MiniInputCaret", palette.blue, palette.bg0)
				highlight("MiniInputAdded", palette.green, palette.bg0)
				highlight("MiniInputHint", palette.grey1, palette.bg0)
				highlight("MiniInputSpecial", palette.orange, palette.bg0)
				highlight("MiniInputHide", palette.yellow, palette.bg1, "bold")
			end
		else
			highlight("MiniPickPromptPrefix", palette.orange, palette.bg2)
			highlight("MiniPickPromptCaret", palette.blue, palette.bg2)
			highlight("MiniInputCaret", palette.blue, palette.bg2)
			highlight("MiniInputAdded", palette.green, palette.bg2)
			highlight("MiniInputHint", palette.grey1, palette.bg2)
			highlight("MiniInputSpecial", palette.orange, palette.bg2)
			highlight("MiniInputHide", palette.yellow, palette.bg4, "bold")
		end
		link("MiniInputPrompt", "FloatTitle")
		highlight("MiniStarterCurrent", palette.none, palette.none, "nocombine")
		highlight("MiniStatuslineDevinfo", palette.grey2, palette.bg3)
		highlight("MiniStatuslineFilename", palette.grey1, palette.bg1)
		highlight("MiniStatuslineModeCommand", palette.bg0, palette.aqua, "bold")
		highlight("MiniStatuslineModeInsert", palette.bg0, palette.statusline2, "bold")
		highlight("MiniStatuslineModeNormal", palette.bg0, palette.statusline1, "bold")
		highlight("MiniStatuslineModeOther", palette.bg0, palette.purple, "bold")
		highlight("MiniStatuslineModeReplace", palette.bg0, palette.orange, "bold")
		highlight("MiniStatuslineModeVisual", palette.bg0, palette.statusline3, "bold")
		highlight("MiniTablineCurrent", palette.fg, palette.bg4)
		highlight("MiniTablineHidden", palette.grey1, palette.bg2)
		highlight("MiniTablineModifiedCurrent", palette.blue, palette.bg4)
		highlight("MiniTablineModifiedHidden", palette.grey1, palette.bg2)
		highlight("MiniTablineModifiedVisible", palette.blue, palette.bg2)
		highlight("MiniTablineTabpagesection", palette.bg0, palette.statusline1, "bold")
		highlight("MiniTablineVisible", palette.fg, palette.bg2)
		highlight("MiniTestEmphasis", palette.none, palette.none, "bold")
		highlight("MiniTestFail", palette.red, palette.none, "bold")
		highlight("MiniTestPass", palette.green, palette.none, "bold")
		highlight("MiniTrailspace", palette.none, palette.red)
		link("MiniAnimateNormalFloat", "NormalFloat")
		link("MiniClueBorder", "FloatBorder")
		link("MiniClueDescGroup", "DiagnosticFloatingWarn")
		link("MiniClueDescSingle", "NormalFloat")
		link("MiniClueNextKey", "DiagnosticFloatingHint")
		link("MiniClueNextKeyWithPostkeys", "DiagnosticFloatingError")
		link("MiniClueSeparator", "DiagnosticFloatingInfo")
		link("MiniClueTitle", "FloatTitle")
		link("MiniCompletionActiveParameter", "LspSignatureActiveParameter")
		link("MiniCursorword", "CurrentWord")
		link("MiniCursorwordCurrent", "CurrentWord")
		link("MiniDepsChangeAdded", "Added")
		link("MiniDepsChangeRemoved", "Removed")
		link("MiniDepsHint", "DiagnosticHint")
		link("MiniDepsInfo", "DiagnosticInfo")
		link("MiniDepsMsgBreaking", "DiagnosticWarn")
		link("MiniDepsPlaceholder", "Comment")
		link("MiniDepsTitle", "Title")
		link("MiniDepsTitleError", "DiffDelete")
		link("MiniDepsTitleSame", "DiffChange")
		link("MiniDepsTitleUpdate", "DiffAdd")
		link("MiniDiffOverAdd", "DiffAdd")
		link("MiniDiffOverChange", "DiffText")
		link("MiniDiffOverContext", "DiffChange")
		link("MiniDiffOverDelete", "DiffDelete")
		link("MiniDiffSignAdd", "GreenSign")
		link("MiniDiffSignChange", "BlueSign")
		link("MiniDiffSignDelete", "RedSign")
		link("MiniIndentscopeSymbol", "Grey")
		link("MiniJump", "Search")
		link("MiniJump2dDim", "Comment")
		link("MiniMapNormal", "NormalFloat")
		link("MiniMapSymbolCount", "Special")
		link("MiniMapSymbolLine", "Title")
		link("MiniMapSymbolView", "Delimiter")
		link("MiniNotifyBorder", "FloatBorder")
		link("MiniNotifyNormal", "NormalFloat")
		link("MiniNotifyTitle", "FloatTitle")
		link("MiniOperatorsExchangeFrom", "IncSearch")
		link("MiniStarterFooter", "Orange")
		link("MiniStarterHeader", "Yellow")
		link("MiniStarterInactive", "Comment")
		link("MiniStarterItem", "Normal")
		link("MiniStarterItemBullet", "Grey")
		link("MiniStarterItemPrefix", "Yellow")
		link("MiniStarterQuery", "Blue")
		link("MiniStarterSection", "Title")
		link("MiniStatuslineFileinfo", "MiniStatuslineDevinfo")
		link("MiniStatuslineInactive", "Grey")
		link("MiniSurround", "IncSearch")
		link("MiniTablineFill", "TabLineFill")
		-- }}}
		-- ggandor/lightspeed.nvim {{{
		highlight("LightspeedLabel", palette.red, palette.none, "bold,underline")
		highlight("LightspeedLabelDistant", palette.blue, palette.none, "bold,underline")
		highlight("LightspeedShortcut", palette.bg0, palette.red, "bold")
		highlight("LightspeedUnlabeledMatch", palette.fg, palette.none, "bold")
		highlight("LightspeedPendingOpArea", palette.bg0, palette.green)
		link("LightspeedMaskedChar", "Purple")
		link("LightspeedGreyWash", "Grey")
		-- }}}
		-- nvim-neotest/neotest {{{
		link("NeotestPassed", "GreenSign")
		link("NeotestFailed", "RedSign")
		link("NeotestRunning", "YellowSign")
		link("NeotestSkipped", "BlueSign")
		-- }}}
		-- carlos-algms/agentic.nvim {{{
		highlight("AgenticDiffAddWord", palette.bg0, palette.bg_green, "bold")
		highlight("AgenticDiffDeleteWord", palette.bg0, palette.bg_red, "bold")
		highlight("AgenticSpinnerGenerating", palette.blue, palette.none, "bold")
		highlight("AgenticSpinnerSearching", palette.yellow, palette.none, "bold")
		highlight("AgenticSpinnerThinking", palette.purple, palette.none, "bold")
		highlight("AgenticStatusCompleted", palette.bg0, palette.green)
		highlight("AgenticStatusFailed", palette.bg0, palette.red)
		highlight("AgenticStatusPending", palette.bg0, palette.purple)
		highlight("AgenticThinking", palette.bg0, palette.bg3)
		highlight("AgenticTitle", palette.bg0, palette.blue, "bold")
		-- }}}
	end
	-- }}}
	-- Extended File Types: {{{
	-- Whitelist: {{{ File type optimizations that will always be loaded.
	-- diff {{{
	link("diffAdded", "Added")
	link("diffRemoved", "Removed")
	link("diffChanged", "Changed")
	link("diffOldFile", "Yellow")
	link("diffNewFile", "Orange")
	link("diffFile", "Aqua")
	link("diffLine", "Grey")
	link("diffIndexLine", "Purple")
	-- }}}
	-- }}}
	-- [vim] " Generate the `after/syntax` directory based on the comment tags in this file.
	-- [vim] " For example, the content between `syn_begin: sh/zsh` and `syn_end` will be placed in `after/syntax/sh/everforest.vim` and `after/syntax/zsh/everforest.vim`.
	-- [vim] if everforest#syn_exists(s:path) " If the syntax files exist.
	-- [vim]   if s:configuration.better_performance
	-- [vim]     if !everforest#syn_newest(s:path, s:last_modified) " Regenerate if it's not up to date.
	-- [vim]       call everforest#syn_clean(s:path, 0)
	-- [vim]       call everforest#syn_gen(s:path, s:last_modified, 'update')
	-- [vim]     endif
	-- [vim]     finish
	-- [vim]   else
	-- [vim]     call everforest#syn_clean(s:path, 1)
	-- [vim]   endif
	-- [vim] else
	-- [vim]   if s:configuration.better_performance
	-- [vim]     call everforest#syn_gen(s:path, s:last_modified, 'generate')
	-- [vim]     finish
	-- [vim]   endif
	-- [vim] endif
	-- syn_begin: vim-plug {{{
	-- https://github.com/junegunn/vim-plug
	highlight("plug1", palette.orange, palette.none, "bold")
	highlight("plugNumber", palette.yellow, palette.none, "bold")
	link("plug2", "Green")
	link("plugBracket", "Grey")
	link("plugName", "Aqua")
	link("plugDash", "Orange")
	link("plugError", "Red")
	link("plugNotLoaded", "Grey")
	link("plugRelDate", "Grey")
	link("plugH2", "Orange")
	link("plugMessage", "Orange")
	link("plugStar", "Red")
	link("plugUpdate", "Blue")
	link("plugDeleted", "Grey")
	link("plugEdge", "Yellow")
	link("plugSha", "Green")
	-- syn_end }}}
	-- syn_begin: packer {{{
	-- https://github.com/wbthomason/packer.nvim
	link("packerSuccess", "Aqua")
	link("packerFail", "Red")
	link("packerStatusSuccess", "Fg")
	link("packerStatusFail", "Fg")
	link("packerWorking", "Yellow")
	link("packerString", "Yellow")
	link("packerPackageNotLoaded", "Grey")
	link("packerRelDate", "Grey")
	link("packerPackageName", "Green")
	link("packerOutput", "Orange")
	link("packerHash", "Green")
	link("packerTimeTrivial", "Blue")
	link("packerTimeHigh", "Red")
	link("packerTimeMedium", "Yellow")
	link("packerTimeLow", "Green")
	-- syn_end }}}
	-- syn_begin: coctree {{{
	-- https://github.com/neoclide/coc.nvim
	link("CocTreeOpenClose", "Aqua")
	link("CocTreeDescription", "Grey")
	for _, kind in ipairs(lsp_kind_color) do
		link("CocSymbol" .. kind[1], kind[2])
	end
	-- syn_end }}}
	-- syn_begin: coc-explorer {{{
	-- https://github.com/weirongxu/coc-explorer
	link("CocExplorerBufferRoot", "Orange")
	link("CocExplorerBufferExpandIcon", "Aqua")
	link("CocExplorerBufferBufnr", "Purple")
	link("CocExplorerBufferModified", "Yellow")
	link("CocExplorerBufferReadonly", "Red")
	link("CocExplorerBufferBufname", "Grey")
	link("CocExplorerBufferFullpath", "Grey")
	link("CocExplorerFileRoot", "Orange")
	link("CocExplorerFileRootName", "Green")
	link("CocExplorerFileExpandIcon", "Aqua")
	link("CocExplorerFileFullpath", "Grey")
	link("CocExplorerFileDirectory", "Green")
	link("CocExplorerFileGitStaged", "Purple")
	link("CocExplorerFileGitUnstaged", "Yellow")
	link("CocExplorerFileGitRootStaged", "Purple")
	link("CocExplorerFileGitRootUnstaged", "Yellow")
	link("CocExplorerGitPathChange", "Fg")
	link("CocExplorerGitContentChange", "Fg")
	link("CocExplorerGitRenamed", "Purple")
	link("CocExplorerGitCopied", "Fg")
	link("CocExplorerGitAdded", "Green")
	link("CocExplorerGitUntracked", "Blue")
	link("CocExplorerGitUnmodified", "Fg")
	link("CocExplorerGitUnmerged", "Orange")
	link("CocExplorerGitMixed", "Aqua")
	link("CocExplorerGitModified", "Yellow")
	link("CocExplorerGitDeleted", "Red")
	link("CocExplorerGitIgnored", "Grey")
	link("CocExplorerFileSize", "Blue")
	link("CocExplorerTimeAccessed", "Aqua")
	link("CocExplorerTimeCreated", "Aqua")
	link("CocExplorerTimeModified", "Aqua")
	link("CocExplorerIndentLine", "Conceal")
	link("CocExplorerHelpDescription", "Grey")
	link("CocExplorerHelpHint", "Grey")
	link("CocExplorerDiagnosticError", "Red")
	link("CocExplorerDiagnosticWarning", "Yellow")
	link("CocExplorerFileHidden", "Grey")
	-- syn_end }}}
	-- syn_begin: tagbar {{{
	-- https://github.com/majutsushi/tagbar
	link("TagbarFoldIcon", "Green")
	link("TagbarSignature", "Green")
	link("TagbarKind", "Red")
	link("TagbarScope", "Orange")
	link("TagbarNestedKind", "Aqua")
	link("TagbarVisibilityPrivate", "Red")
	link("TagbarVisibilityPublic", "Blue")
	-- syn_end }}}
	-- syn_begin: vista/vista_kind/vista_markdown {{{
	-- https://github.com/liuchengxu/vista.vim
	link("VistaBracket", "Grey")
	link("VistaChildrenNr", "Orange")
	link("VistaScope", "Red")
	link("VistaTag", "Green")
	link("VistaPrefix", "Grey")
	link("VistaIcon", "Orange")
	link("VistaScopeKind", "Yellow")
	link("VistaColon", "Grey")
	link("VistaLineNr", "Grey")
	link("VistaHeadNr", "Fg")
	link("VistaPublic", "Green")
	link("VistaProtected", "Yellow")
	link("VistaPrivate", "Red")
	-- syn_end }}}
	-- syn_begin: Outline {{{
	-- https://github.com/simrat39/symbols-outline.nvim
	link("FocusedSymbol", "NormalFloat")
	-- syn_end }}}
	-- syn_begin: aerial {{{
	-- https://github.com/stevearc/aerial.nvim
	link("AerialLine", "CursorLine")
	link("AerialGuide", "LineNr")
	for _, kind in ipairs(lsp_kind_color) do
		link("Aerial" .. kind[1] .. "Icon", kind[2])
	end
	-- syn_end }}}
	-- syn_begin: nerdtree {{{
	-- https://github.com/preservim/nerdtree
	link("NERDTreeDir", "Green")
	link("NERDTreeDirSlash", "Aqua")
	link("NERDTreeOpenable", "Orange")
	link("NERDTreeClosable", "Orange")
	link("NERDTreeFile", "Fg")
	link("NERDTreeExecFile", "Yellow")
	link("NERDTreeUp", "Grey")
	link("NERDTreeCWD", "Aqua")
	link("NERDTreeHelp", "LightGrey")
	link("NERDTreeToggleOn", "Green")
	link("NERDTreeToggleOff", "Red")
	link("NERDTreeFlags", "Orange")
	link("NERDTreeLinkFile", "Grey")
	link("NERDTreeLinkTarget", "Green")
	-- syn_end }}}
	-- syn_begin: dirvish {{{
	-- https://github.com/justinmk/vim-dirvish
	link("DirvishPathTail", "Aqua")
	link("DirvishArg", "Yellow")
	-- syn_end }}}
	-- syn_begin: NvimTree {{{
	-- https://github.com/kyazdani42/nvim-tree.lua
	if not (configuration.transparent_background ~= 0) then
		highlight("NvimTreeNormal", palette.fg, palette.bg_dim)
		highlight("NvimTreeEndOfBuffer", palette.bg_dim, palette.bg_dim)
		highlight("NvimTreeVertSplit", palette.bg0, palette.bg0)
		highlight("NvimTreeCursorLine", palette.none, palette.bg0)
	end
	link("NvimTreeSymlink", "Fg")
	link("NvimTreeFolderName", "Green")
	link("NvimTreeRootFolder", "Grey")
	link("NvimTreeFolderIcon", "Orange")
	link("NvimTreeEmptyFolderName", "Green")
	link("NvimTreeOpenedFolderName", "Green")
	link("NvimTreeExecFile", "Fg")
	link("NvimTreeOpenedHL", "Fg")
	link("NvimTreeSpecialFile", "Fg")
	link("NvimTreeImageFile", "Fg")
	link("NvimTreeIndentMarker", "Grey")
	link("NvimTreeGitDirtyIcon", "Yellow")
	link("NvimTreeGitStagedIcon", "Blue")
	link("NvimTreeGitMergeIcon", "Orange")
	link("NvimTreeGitRenamedIcon", "Purple")
	link("NvimTreeGitNewIcon", "Aqua")
	link("NvimTreeGitDeletedIcon", "Red")
	link("NvimTreeLspDiagnosticsError", "RedSign")
	link("NvimTreeLspDiagnosticsWarning", "YellowSign")
	link("NvimTreeLspDiagnosticsInformation", "BlueSign")
	link("NvimTreeLspDiagnosticsHint", "PurpleSign")
	-- syn_end }}}
	-- syn_begin: fern {{{
	-- https://github.com/lambdalisue/fern.vim
	link("FernMarkedLine", "Purple")
	link("FernMarkedText", "Purple")
	link("FernRootSymbol", "FernRootText")
	link("FernRootText", "Orange")
	link("FernLeafSymbol", "FernLeafText")
	link("FernLeafText", "Fg")
	link("FernBranchSymbol", "FernBranchText")
	link("FernBranchText", "Green")
	link("FernWindowSelectIndicator", "TabLineSel")
	link("FernWindowSelectStatusLine", "TabLine")
	-- syn_end }}}
	-- syn_begin: neo-tree {{{
	-- https://github.com/nvim-neo-tree/neo-tree.nvim
	if not (configuration.transparent_background ~= 0) then
		highlight("NeoTreeNormal", palette.fg, palette.bg_dim)
		highlight("NeoTreeEndOfBuffer", palette.bg_dim, palette.bg_dim)
		highlight("NeoTreeVertSplit", palette.bg0, palette.bg0)
	end
	link("NeoTreeDirectoryIcon", "Orange")
	link("NeoTreeGitAdded", "Green")
	link("NeoTreeGitConflict", "Yellow")
	link("NeoTreeGitDeleted", "Red")
	link("NeoTreeGitIgnored", "Grey")
	link("NeoTreeGitModified", "Blue")
	link("NeoTreeGitUnstaged", "Purple")
	link("NeoTreeGitUntracked", "Fg")
	link("NeoTreeGitStaged", "Purple")
	link("NeoTreeDimText", "Grey")
	link("NeoTreeIndentMarker", "NonText")
	link("NeoTreeNormalNC", "NeoTreeNormal")
	link("NeoTreeSignColumn", "NeoTreeNormal")
	link("NeoTreeRootName", "Title")
	if background == "light" then
		highlight("NeoTreeCursorLine", palette.none, palette.bg0)
	end
	-- syn_end }}}
	-- syn_begin: octo {{{
	-- https://github.com/pwntester/octo.nvim
	highlight("OctoViewer", palette.bg0, palette.blue)
	highlight("OctoGreenFloat", palette.green, palette.bg2)
	highlight("OctoRedFloat", palette.red, palette.bg2)
	highlight("OctoPurpleFloat", palette.purple, palette.bg2)
	highlight("OctoYellowFloat", palette.yellow, palette.bg2)
	highlight("OctoBlueFloat", palette.blue, palette.bg2)
	highlight("OctoGreyFloat", palette.grey1, palette.bg2)
	highlight("OctoBubbleGreen", palette.bg0, palette.green)
	highlight("OctoBubbleRed", palette.bg0, palette.red)
	highlight("OctoBubblePurple", palette.bg0, palette.purple)
	highlight("OctoBubbleYellow", palette.bg0, palette.yellow)
	highlight("OctoBubbleBlue", palette.bg0, palette.blue)
	highlight("OctoBubbleGrey", palette.bg0, palette.grey1)
	link("OctoGreen", "Green")
	link("OctoRed", "Red")
	link("OctoPurple", "Purple")
	link("OctoYellow", "Yellow")
	link("OctoBlue", "Blue")
	link("OctoGrey", "Grey")
	link("OctoBubbleDelimiterGreen", "Green")
	link("OctoBubbleDelimiterRed", "Red")
	link("OctoBubbleDelimiterPurple", "Purple")
	link("OctoBubbleDelimiterYellow", "Yellow")
	link("OctoBubbleDelimiterBlue", "Blue")
	link("OctoBubbleDelimiterGrey", "Grey")
	-- syn_end }}}
	-- syn_begin: netrw {{{
	-- https://www.vim.org/scripts/script.php?script_id=1075
	link("netrwDir", "Green")
	link("netrwClassify", "Green")
	link("netrwLink", "Grey")
	link("netrwSymLink", "Fg")
	link("netrwExe", "Yellow")
	link("netrwComment", "Grey")
	link("netrwList", "Aqua")
	link("netrwHelpCmd", "Blue")
	link("netrwCmdSep", "Grey")
	link("netrwVersion", "Orange")
	-- syn_end }}}
	-- syn_begin: startify/quickmenu {{{
	-- https://github.com/mhinz/vim-startify
	-- https://github.com/skywind3000/quickmenu.vim
	link("StartifyBracket", "Grey")
	link("StartifyFile", "Fg")
	link("StartifyNumber", "Orange")
	link("StartifyPath", "Green")
	link("StartifySlash", "Green")
	link("StartifySection", "Yellow")
	link("StartifyHeader", "Aqua")
	link("StartifySpecial", "Grey")
	link("StartifyFooter", "Grey")
	-- syn_end }}}
	-- syn_begin: quickmenu {{{
	-- https://github.com/skywind3000/quickmenu.vim
	link("QuickmenuOption", "Green")
	link("QuickmenuNumber", "Red")
	link("QuickmenuBracket", "Grey")
	link("QuickmenuHelp", "Green")
	link("QuickmenuSpecial", "Purple")
	link("QuickmenuHeader", "Orange")
	-- syn_end }}}
	-- syn_begin: undotree {{{
	-- https://github.com/mbbill/undotree
	highlight("UndotreeSavedBig", palette.purple, palette.none, "bold")
	link("UndotreeNode", "Orange")
	link("UndotreeNodeCurrent", "Red")
	link("UndotreeSeq", "Green")
	link("UndotreeNext", "Blue")
	link("UndotreeTimeStamp", "Grey")
	link("UndotreeHead", "Yellow")
	link("UndotreeBranch", "Yellow")
	link("UndotreeCurrent", "Aqua")
	link("UndotreeSavedSmall", "Purple")
	-- syn_end }}}
	-- syn_begin: NeogitStatus/NeogitCommitView {{{
	-- https://github.com/TimUntersberger/neogit
	link("NeogitNotificationInfo", "Blue")
	link("NeogitNotificationWarning", "Yellow")
	link("NeogitNotificationError", "Red")
	link("NeogitDiffAdd", "Green")
	link("NeogitDiffDelete", "Red")
	link("NeogitDiffContextHighlight", "CursorLine")
	link("NeogitHunkHeaderHighlight", "TabLine")
	link("NeogitHunkHeader", "TabLineFill")
	link("NeogitCommandCodeNormal", "Green")
	link("NeogitCommandCodeError", "Red")
	link("NeogitCommitViewHeader", "diffIndexLine")
	link("NeogitFilePath", "diffFile")
	-- syn_end }}}
	-- syn_begin: dashboard {{{
	-- https://github.com/glepnir/dashboard-nvim
	link("DashboardHeader", "Yellow")
	link("DashboardCenter", "Green")
	link("DashboardShortcut", "Red")
	link("DashboardFooter", "Orange")
	-- syn_end }}}
	-- syn_begin: markdown {{{
	-- builtin: {{{
	highlight("markdownH1", palette.red, palette.none, "bold")
	highlight("markdownH2", palette.orange, palette.none, "bold")
	highlight("markdownH3", palette.yellow, palette.none, "bold")
	highlight("markdownH4", palette.green, palette.none, "bold")
	highlight("markdownH5", palette.blue, palette.none, "bold")
	highlight("markdownH6", palette.purple, palette.none, "bold")
	highlight("markdownItalic", palette.none, palette.none, "italic")
	highlight("markdownBold", palette.none, palette.none, "bold")
	highlight("markdownItalicDelimiter", palette.grey1, palette.none, "italic")
	link("markdownUrl", "TSURI")
	link("markdownCode", "Green")
	link("markdownCodeBlock", "Aqua")
	link("markdownCodeDelimiter", "Aqua")
	link("markdownBlockquote", "Grey")
	link("markdownListMarker", "Red")
	link("markdownOrderedListMarker", "Red")
	link("markdownRule", "Purple")
	link("markdownHeadingRule", "Grey")
	link("markdownUrlDelimiter", "Grey")
	link("markdownLinkDelimiter", "Grey")
	link("markdownLinkTextDelimiter", "Grey")
	link("markdownHeadingDelimiter", "Grey")
	link("markdownLinkText", "Purple")
	link("markdownUrlTitleDelimiter", "Green")
	link("markdownIdDeclaration", "markdownLinkText")
	link("markdownBoldDelimiter", "Grey")
	link("markdownId", "Yellow")
	-- }}}
	-- vim-markdown: https://github.com/gabrielelana/vim-markdown {{{
	highlight("mkdURL", palette.blue, palette.none, "underline")
	highlight("mkdInlineURL", palette.purple, palette.none, "underline")
	highlight("mkdItalic", palette.grey1, palette.none, "italic")
	link("mkdCodeDelimiter", "Aqua")
	link("mkdBold", "Grey")
	link("mkdLink", "Purple")
	link("mkdHeading", "Grey")
	link("mkdListItem", "Red")
	link("mkdRule", "Purple")
	link("mkdDelimiter", "Grey")
	link("mkdId", "Yellow")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	if has("nvim-0.8") then
		link("@markup.heading.1.markdown", "markdownH1")
		link("@markup.heading.2.markdown", "markdownH2")
		link("@markup.heading.3.markdown", "markdownH3")
		link("@markup.heading.4.markdown", "markdownH4")
		link("@markup.heading.5.markdown", "markdownH5")
		link("@markup.heading.6.markdown", "markdownH6")
		link("@markup.heading.1.marker.markdown", "@conceal")
		link("@markup.heading.2.marker.markdown", "@conceal")
		link("@markup.heading.3.marker.markdown", "@conceal")
		link("@markup.heading.4.marker.markdown", "@conceal")
		link("@markup.heading.5.marker.markdown", "@conceal")
		link("@markup.heading.6.marker.markdown", "@conceal")
		if not has("nvim-0.10") then
			highlight("@markup.italic", palette.none, palette.none, "italic")
			highlight("@markup.strikethrough", palette.none, palette.none, "strikethrough")
		end
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: vimwiki {{{
	highlight("VimwikiHeader1", palette.red, palette.none, "bold")
	highlight("VimwikiHeader2", palette.orange, palette.none, "bold")
	highlight("VimwikiHeader3", palette.yellow, palette.none, "bold")
	highlight("VimwikiHeader4", palette.green, palette.none, "bold")
	highlight("VimwikiHeader5", palette.blue, palette.none, "bold")
	highlight("VimwikiHeader6", palette.purple, palette.none, "bold")
	highlight("VimwikiLink", palette.blue, palette.none, "underline")
	highlight("VimwikiItalic", palette.none, palette.none, "italic")
	highlight("VimwikiBold", palette.none, palette.none, "bold")
	highlight("VimwikiUnderline", palette.none, palette.none, "underline")
	link("VimwikiList", "Red")
	link("VimwikiTag", "Aqua")
	link("VimwikiCode", "Green")
	link("VimwikiHR", "Yellow")
	link("VimwikiHeaderChar", "Grey")
	link("VimwikiMarkers", "Grey")
	link("VimwikiPre", "Green")
	link("VimwikiPreDelim", "Green")
	link("VimwikiNoExistsLink", "Red")
	-- syn_end }}}
	-- syn_begin: rst {{{
	-- builtin: https://github.com/marshallward/vim-restructuredtext {{{
	highlight("rstStandaloneHyperlink", palette.purple, palette.none, "underline")
	link("rstSubstitutionReference", "Blue")
	link("rstInterpretedTextOrHyperlinkReference", "Aqua")
	link("rstTableLines", "Grey")
	-- }}}
	-- syn_end }}}
	-- syn_begin: tex {{{
	-- builtin: http://www.drchip.org/astronaut/vim/index.html#SYNTAX_TEX {{{
	link("texStatement", "Green")
	link("texOnlyMath", "Grey")
	link("texDefName", "Yellow")
	link("texNewCmd", "Orange")
	link("texCmdName", "Blue")
	link("texBeginEnd", "Red")
	link("texBeginEndName", "Blue")
	link("texDocType", "Purple")
	link("texDocTypeArgs", "Orange")
	-- }}}
	-- vimtex: https://github.com/lervag/vimtex {{{
	link("texCmd", "Green")
	link("texCmdClass", "Purple")
	link("texCmdTitle", "Purple")
	link("texCmdAuthor", "Purple")
	link("texCmdPart", "Purple")
	link("texCmdBib", "Purple")
	link("texCmdPackage", "Yellow")
	link("texCmdNew", "Yellow")
	link("texArgNew", "Orange")
	link("texPartArgTitle", "BlueItalic")
	link("texFileArg", "BlueItalic")
	link("texEnvArgName", "BlueItalic")
	link("texMathEnvArgName", "BlueItalic")
	link("texTitleArg", "BlueItalic")
	link("texAuthorArg", "BlueItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: html/markdown/javascriptreact/typescriptreact {{{
	-- builtin: https://notabug.org/jorgesumle/vim-html-syntax {{{
	highlight("htmlH1", palette.red, palette.none, "bold")
	highlight("htmlH2", palette.orange, palette.none, "bold")
	highlight("htmlH3", palette.yellow, palette.none, "bold")
	highlight("htmlH4", palette.green, palette.none, "bold")
	highlight("htmlH5", palette.blue, palette.none, "bold")
	highlight("htmlH6", palette.purple, palette.none, "bold")
	highlight("htmlLink", palette.none, palette.none, "underline")
	highlight("htmlBold", palette.none, palette.none, "bold")
	highlight("htmlBoldUnderline", palette.none, palette.none, "bold,underline")
	highlight("htmlBoldItalic", palette.none, palette.none, "bold,italic")
	highlight("htmlBoldUnderlineItalic", palette.none, palette.none, "bold,underline,italic")
	highlight("htmlUnderline", palette.none, palette.none, "underline")
	highlight("htmlUnderlineItalic", palette.none, palette.none, "underline,italic")
	highlight("htmlItalic", palette.none, palette.none, "italic")
	link("htmlTag", "Green")
	link("htmlEndTag", "Blue")
	link("htmlTagN", "OrangeItalic")
	link("htmlTagName", "OrangeItalic")
	link("htmlArg", "Aqua")
	link("htmlScriptTag", "Purple")
	link("htmlSpecialTagName", "RedItalic")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("htmlTSText", "TSNone")
	if has("nvim-0.8") then
		link("@text.html", "htmlTSText")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: xml {{{
	-- builtin: https://github.com/chrisbra/vim-xml-ftplugin {{{
	link("xmlTag", "Green")
	link("xmlEndTag", "Blue")
	link("xmlTagName", "OrangeItalic")
	link("xmlEqual", "Orange")
	link("xmlAttrib", "Aqua")
	link("xmlEntity", "Red")
	link("xmlEntityPunct", "Red")
	link("xmlDocTypeDecl", "Grey")
	link("xmlDocTypeKeyword", "PurpleItalic")
	link("xmlCdataStart", "Grey")
	link("xmlCdataCdata", "Purple")
	-- }}}
	-- syn_end }}}
	-- syn_begin: css/scss/sass/less {{{
	-- builtin: https://github.com/JulesWang/css.vim {{{
	link("cssAttrComma", "Fg")
	link("cssBraces", "Fg")
	link("cssTagName", "PurpleItalic")
	link("cssClassNameDot", "Red")
	link("cssClassName", "RedItalic")
	link("cssFunctionName", "Yellow")
	link("cssAttr", "Orange")
	link("cssProp", "Aqua")
	link("cssCommonAttr", "Yellow")
	link("cssPseudoClassId", "Blue")
	link("cssPseudoClassFn", "Green")
	link("cssPseudoClass", "Purple")
	link("cssImportant", "RedItalic")
	link("cssSelectorOp", "Orange")
	link("cssSelectorOp2", "Orange")
	link("cssColor", "Green")
	link("cssAttributeSelector", "Aqua")
	link("cssUnitDecorators", "Orange")
	link("cssValueLength", "Green")
	link("cssValueInteger", "Green")
	link("cssValueNumber", "Green")
	link("cssValueAngle", "Green")
	link("cssValueTime", "Green")
	link("cssValueFrequency", "Green")
	link("cssVendor", "Grey")
	link("cssNoise", "Grey")
	-- }}}
	-- syn_end }}}
	-- syn_begin: scss {{{
	-- scss-syntax: https://github.com/cakebaker/scss-syntax.vim {{{
	link("scssMixinName", "Yellow")
	link("scssSelectorChar", "Red")
	link("scssSelectorName", "RedItalic")
	link("scssInterpolationDelimiter", "Green")
	link("scssVariableValue", "Green")
	link("scssNull", "Purple")
	link("scssBoolean", "Purple")
	link("scssVariableAssignment", "Grey")
	link("scssForKeyword", "PurpleItalic")
	link("scssAttribute", "Orange")
	link("scssFunctionName", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: sass {{{
	-- builtin: {{{
	link("sassProperty", "Aqua")
	link("sassAmpersand", "Orange")
	link("sassClass", "RedItalic")
	link("sassClassChar", "Red")
	link("sassMixing", "PurpleItalic")
	link("sassMixinName", "Orange")
	link("sassCssAttribute", "Yellow")
	link("sassInterpolationDelimiter", "Green")
	link("sassFunction", "Yellow")
	link("sassControl", "RedItalic")
	link("sassFor", "RedItalic")
	link("sassFunctionName", "Green")
	-- }}}
	-- syn_end }}}
	-- syn_begin: less {{{
	-- vim-less: https://github.com/groenewege/vim-less {{{
	link("lessMixinChar", "Grey")
	link("lessClass", "RedItalic")
	link("lessVariable", "Blue")
	link("lessAmpersandChar", "Orange")
	link("lessFunction", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: javascript/javascriptreact {{{
	-- builtin: http://www.fleiner.com/vim/syntax/javascript.vim {{{
	link("javaScriptNull", "Aqua")
	link("javaScriptNumber", "Number")
	link("javaScriptIdentifier", "Orange")
	link("javaScriptGlobal", "Purple")
	link("javaScriptMessage", "Yellow")
	link("javaScriptFunction", "Keyword")
	link("javaScriptOperator", "Orange")
	link("javaScriptMember", "Aqua")
	-- }}}
	-- vim-javascript: https://github.com/pangloss/vim-javascript {{{
	link("jsString", "Aqua")
	link("jsTemplateString", "jsString")
	link("jsThis", "Purple")
	link("jsUndefined", "Aqua")
	link("jsNull", "Aqua")
	link("jsNan", "Aqua")
	link("jsSuper", "Purple")
	link("jsPrototype", "Purple")
	link("jsFunction", "Keyword")
	link("jsGlobalNodeObjects", "Include")
	link("jsGlobalObjects", "Yellow")
	link("jsArrowFunction", "Purple")
	link("jsArrowFuncArgs", "Blue")
	link("jsFuncArgs", "Identifier")
	link("jsBlockLabel", "Aqua")
	link("jsClassDefinition", "Type")
	link("jsClassStringKey", "Aqua")
	link("jsDot", "Grey")
	link("jsObjectColon", "Grey")
	link("jsDestructuringBlock", "Blue")
	link("jsModuleKeyword", "Yellow")
	link("jsTemplateExpression", "Yellow")
	link("jsTemplateBraces", "Yellow")
	link("jsClassMethodType", "Orange")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("javascriptTSInclude", "Purple")
	if has("nvim-0.8") then
		link("@include.javascript", "javascriptTSInclude")
		link("@keyword.import.javascript", "javascriptTSInclude")
	end
	if has("nvim-0.9") then
		link("@lsp.typemod.variable.defaultLibrary.javascript", "TSConstBuiltin")
		link("@lsp.typemod.variable.defaultLibrary.javascriptreact", "TSConstBuiltin")
	end
	-- }}}
	-- yajs: https://github.com/othree/yajs.vim {{{
	link("javascriptEndColons", "Fg")
	link("javascriptOpSymbol", "Orange")
	link("javascriptOpSymbols", "Orange")
	link("javascriptVariable", "Orange")
	link("javascriptObjectLabel", "Fg")
	link("javascriptObjectLabelColon", "Grey")
	link("javascriptPropertyNameString", "Aqua")
	link("javascriptFuncArg", "Blue")
	link("javascriptIdentifier", "Purple")
	link("javascriptArrowFunc", "Purple")
	link("javascriptTemplate", "Yellow")
	link("javascriptTemplateSubstitution", "Yellow")
	link("javascriptTemplateSB", "Yellow")
	link("javascriptNodeGlobal", "PurpleItalic")
	link("javascriptDocTags", "PurpleItalic")
	link("javascriptDocNotation", "Purple")
	link("javascriptClassSuper", "Purple")
	link("javascriptClassName", "Yellow")
	link("javascriptClassSuperName", "Yellow")
	link("javascriptBrackets", "Fg")
	link("javascriptBraces", "Fg")
	link("javascriptLabel", "Purple")
	link("javascriptDotNotation", "Grey")
	link("javascriptGlobalArrayDot", "Grey")
	link("javascriptGlobalBigIntDot", "Grey")
	link("javascriptGlobalDateDot", "Grey")
	link("javascriptGlobalJSONDot", "Grey")
	link("javascriptGlobalMathDot", "Grey")
	link("javascriptGlobalNumberDot", "Grey")
	link("javascriptGlobalObjectDot", "Grey")
	link("javascriptGlobalPromiseDot", "Grey")
	link("javascriptGlobalRegExpDot", "Grey")
	link("javascriptGlobalStringDot", "Grey")
	link("javascriptGlobalSymbolDot", "Grey")
	link("javascriptGlobalURLDot", "Grey")
	link("javascriptMethod", "Green")
	link("javascriptMethodName", "Green")
	link("javascriptObjectMethodName", "Green")
	link("javascriptGlobalMethod", "Green")
	link("javascriptDOMStorageMethod", "Green")
	link("javascriptFileMethod", "Green")
	link("javascriptFileReaderMethod", "Green")
	link("javascriptFileListMethod", "Green")
	link("javascriptBlobMethod", "Green")
	link("javascriptURLStaticMethod", "Green")
	link("javascriptNumberStaticMethod", "Green")
	link("javascriptNumberMethod", "Green")
	link("javascriptDOMNodeMethod", "Green")
	link("javascriptES6BigIntStaticMethod", "Green")
	link("javascriptBOMWindowMethod", "Green")
	link("javascriptHeadersMethod", "Green")
	link("javascriptRequestMethod", "Green")
	link("javascriptResponseMethod", "Green")
	link("javascriptES6SetMethod", "Green")
	link("javascriptReflectMethod", "Green")
	link("javascriptPaymentMethod", "Green")
	link("javascriptPaymentResponseMethod", "Green")
	link("javascriptTypedArrayStaticMethod", "Green")
	link("javascriptGeolocationMethod", "Green")
	link("javascriptES6MapMethod", "Green")
	link("javascriptServiceWorkerMethod", "Green")
	link("javascriptCacheMethod", "Green")
	link("javascriptFunctionMethod", "Green")
	link("javascriptXHRMethod", "Green")
	link("javascriptBOMNavigatorMethod", "Green")
	link("javascriptServiceWorkerMethod", "Green")
	link("javascriptDOMEventTargetMethod", "Green")
	link("javascriptDOMEventMethod", "Green")
	link("javascriptIntlMethod", "Green")
	link("javascriptDOMDocMethod", "Green")
	link("javascriptStringStaticMethod", "Green")
	link("javascriptStringMethod", "Green")
	link("javascriptSymbolStaticMethod", "Green")
	link("javascriptRegExpMethod", "Green")
	link("javascriptObjectStaticMethod", "Green")
	link("javascriptObjectMethod", "Green")
	link("javascriptBOMLocationMethod", "Green")
	link("javascriptJSONStaticMethod", "Green")
	link("javascriptGeneratorMethod", "Green")
	link("javascriptEncodingMethod", "Green")
	link("javascriptPromiseStaticMethod", "Green")
	link("javascriptPromiseMethod", "Green")
	link("javascriptBOMHistoryMethod", "Green")
	link("javascriptDOMFormMethod", "Green")
	link("javascriptClipboardMethod", "Green")
	link("javascriptTypedArrayStaticMethod", "Green")
	link("javascriptBroadcastMethod", "Green")
	link("javascriptDateStaticMethod", "Green")
	link("javascriptDateMethod", "Green")
	link("javascriptConsoleMethod", "Green")
	link("javascriptArrayStaticMethod", "Green")
	link("javascriptArrayMethod", "Green")
	link("javascriptMathStaticMethod", "Green")
	link("javascriptSubtleCryptoMethod", "Green")
	link("javascriptCryptoMethod", "Green")
	link("javascriptProp", "Aqua")
	link("javascriptBOMWindowProp", "Aqua")
	link("javascriptDOMStorageProp", "Aqua")
	link("javascriptFileReaderProp", "Aqua")
	link("javascriptURLUtilsProp", "Aqua")
	link("javascriptNumberStaticProp", "Aqua")
	link("javascriptDOMNodeProp", "Aqua")
	link("javascriptRequestProp", "Aqua")
	link("javascriptResponseProp", "Aqua")
	link("javascriptES6SetProp", "Aqua")
	link("javascriptPaymentProp", "Aqua")
	link("javascriptPaymentResponseProp", "Aqua")
	link("javascriptPaymentAddressProp", "Aqua")
	link("javascriptPaymentShippingOptionProp", "Aqua")
	link("javascriptTypedArrayStaticProp", "Aqua")
	link("javascriptServiceWorkerProp", "Aqua")
	link("javascriptES6MapProp", "Aqua")
	link("javascriptRegExpStaticProp", "Aqua")
	link("javascriptRegExpProp", "Aqua")
	link("javascriptXHRProp", "Aqua")
	link("javascriptBOMNavigatorProp", "Green")
	link("javascriptDOMEventProp", "Aqua")
	link("javascriptBOMNetworkProp", "Aqua")
	link("javascriptDOMDocProp", "Aqua")
	link("javascriptSymbolStaticProp", "Aqua")
	link("javascriptSymbolProp", "Aqua")
	link("javascriptBOMLocationProp", "Aqua")
	link("javascriptEncodingProp", "Aqua")
	link("javascriptCryptoProp", "Aqua")
	link("javascriptBOMHistoryProp", "Aqua")
	link("javascriptDOMFormProp", "Aqua")
	link("javascriptDataViewProp", "Aqua")
	link("javascriptBroadcastProp", "Aqua")
	link("javascriptMathStaticProp", "Aqua")
	-- }}}
	-- vim-jsx-pretty: https://github.com/maxmellon/vim-jsx-pretty {{{
	link("jsxTagName", "OrangeItalic")
	link("jsxOpenPunct", "Green")
	link("jsxClosePunct", "Blue")
	link("jsxEscapeJs", "Blue")
	link("jsxAttrib", "Aqua")
	-- }}}
	-- syn_end }}}
	-- syn_begin: typescript/typescriptreact {{{
	-- vim-typescript: https://github.com/leafgarland/typescript-vim {{{
	link("typescriptSource", "PurpleItalic")
	link("typescriptMessage", "Yellow")
	link("typescriptGlobalObjects", "Aqua")
	link("typescriptInterpolation", "Yellow")
	link("typescriptInterpolationDelimiter", "Yellow")
	link("typescriptBraces", "Fg")
	link("typescriptParens", "Fg")
	-- }}}
	-- yats: https:github.com/HerringtonDarkholme/yats.vim {{{
	link("typescriptMethodAccessor", "OrangeItalic")
	link("typescriptVariable", "Orange")
	link("typescriptVariableDeclaration", "Blue")
	link("typescriptTypeReference", "Yellow")
	link("typescriptBraces", "Fg")
	link("typescriptEnumKeyword", "RedItalic")
	link("typescriptEnum", "Yellow")
	link("typescriptIdentifierName", "Aqua")
	link("typescriptProp", "Aqua")
	link("typescriptCall", "Blue")
	link("typescriptInterfaceName", "Yellow")
	link("typescriptEndColons", "Fg")
	link("typescriptMember", "Aqua")
	link("typescriptMemberOptionality", "Orange")
	link("typescriptObjectLabel", "Aqua")
	link("typescriptArrowFunc", "Purple")
	link("typescriptAbstract", "Orange")
	link("typescriptObjectColon", "Grey")
	link("typescriptTypeAnnotation", "Grey")
	link("typescriptAssign", "Orange")
	link("typescriptBinaryOp", "Orange")
	link("typescriptUnaryOp", "Orange")
	link("typescriptFuncComma", "Fg")
	link("typescriptClassName", "Yellow")
	link("typescriptClassHeritage", "Yellow")
	link("typescriptInterfaceHeritage", "Yellow")
	link("typescriptIdentifier", "Purple")
	link("typescriptGlobal", "Purple")
	link("typescriptOperator", "RedItalic")
	link("typescriptNodeGlobal", "PurpleItalic")
	link("typescriptExport", "PurpleItalic")
	link("typescriptDefaultParam", "Orange")
	link("typescriptImport", "PurpleItalic")
	link("typescriptTypeParameter", "Yellow")
	link("typescriptReadonlyModifier", "Orange")
	link("typescriptAccessibilityModifier", "Orange")
	link("typescriptAmbientDeclaration", "RedItalic")
	link("typescriptTemplateSubstitution", "Yellow")
	link("typescriptTemplateSB", "Yellow")
	link("typescriptExceptions", "RedItalic")
	link("typescriptCastKeyword", "RedItalic")
	link("typescriptOptionalMark", "Orange")
	link("typescriptNull", "Aqua")
	link("typescriptMappedIn", "RedItalic")
	link("typescriptFuncTypeArrow", "Purple")
	link("typescriptTernaryOp", "Orange")
	link("typescriptParenExp", "Blue")
	link("typescriptIndexExpr", "Blue")
	link("typescriptDotNotation", "Grey")
	link("typescriptGlobalNumberDot", "Grey")
	link("typescriptGlobalStringDot", "Grey")
	link("typescriptGlobalArrayDot", "Grey")
	link("typescriptGlobalObjectDot", "Grey")
	link("typescriptGlobalSymbolDot", "Grey")
	link("typescriptGlobalMathDot", "Grey")
	link("typescriptGlobalDateDot", "Grey")
	link("typescriptGlobalJSONDot", "Grey")
	link("typescriptGlobalRegExpDot", "Grey")
	link("typescriptGlobalPromiseDot", "Grey")
	link("typescriptGlobalURLDot", "Grey")
	link("typescriptGlobalMethod", "Green")
	link("typescriptDOMStorageMethod", "Green")
	link("typescriptFileMethod", "Green")
	link("typescriptFileReaderMethod", "Green")
	link("typescriptFileListMethod", "Green")
	link("typescriptBlobMethod", "Green")
	link("typescriptURLStaticMethod", "Green")
	link("typescriptNumberStaticMethod", "Green")
	link("typescriptNumberMethod", "Green")
	link("typescriptDOMNodeMethod", "Green")
	link("typescriptPaymentMethod", "Green")
	link("typescriptPaymentResponseMethod", "Green")
	link("typescriptHeadersMethod", "Green")
	link("typescriptRequestMethod", "Green")
	link("typescriptResponseMethod", "Green")
	link("typescriptES6SetMethod", "Green")
	link("typescriptReflectMethod", "Green")
	link("typescriptBOMWindowMethod", "Green")
	link("typescriptGeolocationMethod", "Green")
	link("typescriptServiceWorkerMethod", "Green")
	link("typescriptCacheMethod", "Green")
	link("typescriptES6MapMethod", "Green")
	link("typescriptFunctionMethod", "Green")
	link("typescriptRegExpMethod", "Green")
	link("typescriptXHRMethod", "Green")
	link("typescriptBOMNavigatorMethod", "Green")
	link("typescriptServiceWorkerMethod", "Green")
	link("typescriptIntlMethod", "Green")
	link("typescriptDOMEventTargetMethod", "Green")
	link("typescriptDOMEventMethod", "Green")
	link("typescriptDOMDocMethod", "Green")
	link("typescriptStringStaticMethod", "Green")
	link("typescriptStringMethod", "Green")
	link("typescriptSymbolStaticMethod", "Green")
	link("typescriptObjectStaticMethod", "Green")
	link("typescriptObjectMethod", "Green")
	link("typescriptJSONStaticMethod", "Green")
	link("typescriptEncodingMethod", "Green")
	link("typescriptBOMLocationMethod", "Green")
	link("typescriptPromiseStaticMethod", "Green")
	link("typescriptPromiseMethod", "Green")
	link("typescriptSubtleCryptoMethod", "Green")
	link("typescriptCryptoMethod", "Green")
	link("typescriptBOMHistoryMethod", "Green")
	link("typescriptDOMFormMethod", "Green")
	link("typescriptConsoleMethod", "Green")
	link("typescriptDateStaticMethod", "Green")
	link("typescriptDateMethod", "Green")
	link("typescriptArrayStaticMethod", "Green")
	link("typescriptArrayMethod", "Green")
	link("typescriptMathStaticMethod", "Green")
	link("typescriptStringProperty", "Aqua")
	link("typescriptDOMStorageProp", "Aqua")
	link("typescriptFileReaderProp", "Aqua")
	link("typescriptURLUtilsProp", "Aqua")
	link("typescriptNumberStaticProp", "Aqua")
	link("typescriptDOMNodeProp", "Aqua")
	link("typescriptBOMWindowProp", "Aqua")
	link("typescriptRequestProp", "Aqua")
	link("typescriptResponseProp", "Aqua")
	link("typescriptPaymentProp", "Aqua")
	link("typescriptPaymentResponseProp", "Aqua")
	link("typescriptPaymentAddressProp", "Aqua")
	link("typescriptPaymentShippingOptionProp", "Aqua")
	link("typescriptES6SetProp", "Aqua")
	link("typescriptServiceWorkerProp", "Aqua")
	link("typescriptES6MapProp", "Aqua")
	link("typescriptRegExpStaticProp", "Aqua")
	link("typescriptRegExpProp", "Aqua")
	link("typescriptBOMNavigatorProp", "Green")
	link("typescriptXHRProp", "Aqua")
	link("typescriptDOMEventProp", "Aqua")
	link("typescriptDOMDocProp", "Aqua")
	link("typescriptBOMNetworkProp", "Aqua")
	link("typescriptSymbolStaticProp", "Aqua")
	link("typescriptEncodingProp", "Aqua")
	link("typescriptBOMLocationProp", "Aqua")
	link("typescriptCryptoProp", "Aqua")
	link("typescriptDOMFormProp", "Aqua")
	link("typescriptBOMHistoryProp", "Aqua")
	link("typescriptMathStaticProp", "Aqua")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("typescriptTSInclude", "Purple")
	link("tsxTSConstructor", "TSType")
	if has("nvim-0.8") then
		link("@include.typescript", "typescriptTSInclude")
		link("@keyword.import.typescript", "typescriptTSInclude")
		link("@keyword.import.tsx", "typescriptTSInclude")
		link("@constructor.tsx", "tsxTSConstructor")
		link("@punctuation.special.typescript", "TSOperator")
		link("@punctuation.special.tsx", "TSOperator")
	end
	if has("nvim-0.9") then
		link("@lsp.typemod.variable.defaultLibrary.typescript", "TSConstBuiltin")
		link("@lsp.typemod.variable.defaultLibrary.typescriptreact", "TSConstBuiltin")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: dart {{{
	-- dart-lang: https://github.com/dart-lang/dart-vim-plugin {{{
	link("dartCoreClasses", "Aqua")
	link("dartTypeName", "Aqua")
	link("dartInterpolation", "Blue")
	link("dartTypeDef", "RedItalic")
	link("dartClassDecl", "RedItalic")
	link("dartLibrary", "PurpleItalic")
	link("dartMetadata", "Blue")
	-- }}}
	-- syn_end }}}
	-- syn_begin: coffee {{{
	-- vim-coffee-script: https://github.com/kchmck/vim-coffee-script {{{
	link("coffeeExtendedOp", "Orange")
	link("coffeeSpecialOp", "Fg")
	link("coffeeDotAccess", "Grey")
	link("coffeeCurly", "Fg")
	link("coffeeParen", "Fg")
	link("coffeeBracket", "Fg")
	link("coffeeParens", "Blue")
	link("coffeeBrackets", "Blue")
	link("coffeeCurlies", "Blue")
	link("coffeeOperator", "RedItalic")
	link("coffeeStatement", "Orange")
	link("coffeeSpecialIdent", "Purple")
	link("coffeeObject", "Purple")
	link("coffeeObjAssign", "Aqua")
	-- }}}
	-- syn_end }}}
	-- syn_begin: purescript {{{
	-- purescript-vim: https://github.com/purescript-contrib/purescript-vim {{{
	link("purescriptModuleKeyword", "PurpleItalic")
	link("purescriptModule", "Aqua")
	link("purescriptModuleParams", "Blue")
	link("purescriptAsKeyword", "OrangeItalic")
	link("purescriptHidingKeyword", "OrangeItalic")
	link("purescriptWhere", "OrangeItalic")
	link("purescriptIdentifier", "Blue")
	link("purescriptFunction", "Yellow")
	link("purescriptType", "Aqua")
	-- }}}
	-- syn_end }}}
	-- syn_begin: c/cpp/objc/objcpp {{{
	-- vim-cpp-enhanced-highlight: https://github.com/octol/vim-cpp-enhanced-highlight {{{
	link("cppSTLnamespace", "Purple")
	link("cppSTLtype", "Yellow")
	link("cppAccess", "PurpleItalic")
	link("cppStructure", "RedItalic")
	link("cppSTLios", "Aqua")
	link("cppSTLiterator", "PurpleItalic")
	link("cppSTLexception", "Purple")
	-- }}}
	-- vim-cpp-modern: https://github.com/bfrg/vim-cpp-modern {{{
	link("cppSTLVariable", "Aqua")
	-- }}}
	-- chromatica: https://github.com/arakashic/chromatica.nvim {{{
	link("Member", "TSVariable")
	link("Variable", "TSVariable")
	link("Namespace", "TSNamespace")
	link("EnumConstant", "TSNumber")
	link("chromaticaException", "TSException")
	link("chromaticaCast", "TSLabel")
	link("OperatorOverload", "TSOperator")
	link("AccessQual", "TSOperator")
	link("Linkage", "TSOperator")
	link("AutoType", "TSType")
	-- }}}
	-- vim-lsp-cxx-highlight https://github.com/jackguo380/vim-lsp-cxx-highlight {{{
	link("LspCxxHlSkippedRegion", "Grey")
	link("LspCxxHlSkippedRegionBeginEnd", "TSKeyword")
	link("LspCxxHlGroupEnumConstant", "BlueItalic")
	link("LspCxxHlGroupNamespace", "TSNamespace")
	link("LspCxxHlGroupMemberVariable", "TSVariable")
	-- }}}
	-- syn_end }}}
	-- syn_begin: objc {{{
	-- builtin: {{{
	link("objcModuleImport", "PurpleItalic")
	link("objcException", "RedItalic")
	link("objcProtocolList", "Aqua")
	link("objcObjDef", "PurpleItalic")
	link("objcDirective", "RedItalic")
	link("objcPropertyAttribute", "Orange")
	link("objcHiddenArgument", "Aqua")
	-- }}}
	-- syn_end }}}
	-- syn_begin: cs {{{
	-- builtin: https://github.com/nickspoons/vim-cs {{{
	link("csUnspecifiedStatement", "PurpleItalic")
	link("csStorage", "RedItalic")
	link("csClass", "RedItalic")
	link("csNewType", "Aqua")
	link("csContextualStatement", "PurpleItalic")
	link("csInterpolationDelimiter", "Yellow")
	link("csInterpolation", "Yellow")
	link("csEndColon", "Fg")
	-- }}}
	-- syn_end }}}
	-- syn_begin: python {{{
	-- builtin: {{{
	link("pythonBuiltin", "Yellow")
	link("pythonExceptions", "Purple")
	link("pythonDecoratorName", "Blue")
	-- }}}
	-- python-syntax: https://github.com/vim-python/python-syntax {{{
	link("pythonExClass", "Purple")
	link("pythonBuiltinType", "Yellow")
	link("pythonBuiltinObj", "Blue")
	link("pythonDottedName", "PurpleItalic")
	link("pythonBuiltinFunc", "Green")
	link("pythonFunction", "Aqua")
	link("pythonDecorator", "Orange")
	link("pythonInclude", "Include")
	link("pythonImport", "PreProc")
	link("pythonRun", "Blue")
	link("pythonCoding", "Grey")
	link("pythonOperator", "Orange")
	link("pythonConditional", "RedItalic")
	link("pythonRepeat", "RedItalic")
	link("pythonException", "RedItalic")
	link("pythonNone", "Aqua")
	link("pythonDot", "Grey")
	-- }}}
	-- semshi: https://github.com/numirias/semshi {{{
	highlight("semshiUnresolved", palette.yellow, palette.none, "undercurl")
	link("semshiImported", "TSInclude")
	link("semshiParameter", "TSParameter")
	link("semshiParameterUnused", "Grey")
	link("semshiSelf", "TSVariableBuiltin")
	link("semshiGlobal", "TSType")
	link("semshiBuiltin", "TSTypeBuiltin")
	link("semshiAttribute", "TSAttribute")
	link("semshiLocal", "TSKeyword")
	link("semshiFree", "TSKeyword")
	link("semshiSelected", "CurrentWord")
	link("semshiErrorSign", "RedSign")
	link("semshiErrorChar", "RedSign")
	-- }}}
	-- syn_end }}}
	-- syn_begin: lua {{{
	-- builtin: {{{
	link("luaFunc", "Green")
	link("luaFunction", "Aqua")
	link("luaTable", "Fg")
	link("luaIn", "RedItalic")
	-- }}}
	-- vim-lua: https://github.com/tbastos/vim-lua {{{
	link("luaFuncCall", "Green")
	link("luaLocal", "Orange")
	link("luaSpecialValue", "Green")
	link("luaBraces", "Fg")
	link("luaBuiltIn", "Purple")
	link("luaNoise", "Grey")
	link("luaLabel", "Purple")
	link("luaFuncTable", "Yellow")
	link("luaFuncArgName", "Blue")
	link("luaEllipsis", "Orange")
	link("luaDocTag", "Green")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("luaTSConstructor", "luaBraces")
	if has("nvim-0.8") then
		link("@constructor.lua", "luaTSConstructor")
	end
	if has("nvim-0.9") then
		highlight("@lsp.type.variable.lua", palette.none, palette.none)
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: moon {{{
	-- moonscript-vim: https://github.com/leafo/moonscript-vim {{{
	link("moonInterpDelim", "Yellow")
	link("moonInterp", "Blue")
	link("moonFunction", "Green")
	link("moonLuaFunc", "Aqua")
	link("moonSpecialVar", "Purple")
	link("moonObject", "Yellow")
	link("moonDotAccess", "Grey")
	-- }}}
	-- syn_end }}}
	-- syn_begin: java {{{
	-- builtin: {{{
	link("javaClassDecl", "RedItalic")
	link("javaMethodDecl", "RedItalic")
	link("javaVarArg", "Green")
	link("javaAnnotation", "Blue")
	link("javaUserLabel", "Purple")
	link("javaTypedef", "Aqua")
	link("javaParen", "Fg")
	link("javaParen1", "Fg")
	link("javaParen2", "Fg")
	link("javaParen3", "Fg")
	link("javaParen4", "Fg")
	link("javaParen5", "Fg")
	-- }}}
	-- syn_end }}}
	-- syn_begin: kotlin {{{
	-- kotlin-vim: https://github.com/udalov/kotlin-vim {{{
	link("ktSimpleInterpolation", "Yellow")
	link("ktComplexInterpolation", "Yellow")
	link("ktComplexInterpolationBrace", "Yellow")
	link("ktStructure", "RedItalic")
	link("ktKeyword", "Aqua")
	-- }}}
	-- syn_end }}}
	-- syn_begin: scala {{{
	-- builtin: https://github.com/derekwyatt/vim-scala {{{
	link("scalaNameDefinition", "Aqua")
	link("scalaInterpolationBoundary", "Yellow")
	link("scalaInterpolation", "Blue")
	link("scalaTypeOperator", "Orange")
	link("scalaOperator", "Orange")
	link("scalaKeywordModifier", "Orange")
	-- }}}
	-- syn_end }}}
	-- syn_begin: go {{{
	-- builtin: https://github.com/fatih/vim-go {{{
	link("goPackage", "Define")
	link("goImport", "Include")
	link("goVar", "OrangeItalic")
	link("goConst", "goVar")
	link("goType", "Yellow")
	link("goSignedInts", "goType")
	link("goUnsignedInts", "goType")
	link("goFloats", "goType")
	link("goComplexes", "goType")
	link("goVarDefs", "Aqua")
	link("goDeclType", "OrangeItalic")
	link("goFunctionCall", "Function")
	link("goPredefinedIdentifiers", "Aqua")
	link("goBuiltins", "Function")
	link("goVarArgs", "Grey")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("goTSInclude", "Purple")
	link("goTSNamespace", "Fg")
	link("goTSConstBuiltin", "AquaItalic")
	if has("nvim-0.8") then
		link("@include.go", "goTSInclude")
		link("@namespace.go", "goTSNamespace")
		link("@module.go", "goTSNamespace")
		link("@constant.builtin.go", "goTSConstBuiltin")
	end
	if has("nvim-0.9") then
		link("@lsp.typemod.variable.defaultLibrary.go", "goTSConstBuiltin")
		link("@lsp.type.namespace.go", "goTSNamespace")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: rust {{{
	-- builtin: https://github.com/rust-lang/rust.vim {{{
	link("rustStructure", "Orange")
	link("rustIdentifier", "Purple")
	link("rustModPath", "Orange")
	link("rustModPathSep", "Grey")
	link("rustSelf", "Blue")
	link("rustSuper", "Blue")
	link("rustDeriveTrait", "PurpleItalic")
	link("rustEnumVariant", "Purple")
	link("rustMacroVariable", "Blue")
	link("rustAssert", "Aqua")
	link("rustPanic", "Aqua")
	link("rustPubScopeCrate", "PurpleItalic")
	-- }}}
	-- coc-rust-analyzer: https://github.com/fannheyward/coc-rust-analyzer {{{
	link("CocRustChainingHint", "Grey")
	link("CocRustTypeHint", "Grey")
	-- }}}
	-- syn_end }}}
	-- syn_begin: swift {{{
	-- swift.vim: https://github.com/keith/swift.vim {{{
	link("swiftInterpolatedWrapper", "Yellow")
	link("swiftInterpolatedString", "Blue")
	link("swiftProperty", "Aqua")
	link("swiftTypeDeclaration", "Orange")
	link("swiftClosureArgument", "Purple")
	-- }}}
	-- syn_end }}}
	-- syn_begin: php {{{
	-- builtin: https://jasonwoof.com/gitweb/?p=vim-syntax.git;a=blob;f=php.vim;hb=HEAD {{{
	link("phpVarSelector", "Blue")
	link("phpDefine", "OrangeItalic")
	link("phpStructure", "RedItalic")
	link("phpSpecialFunction", "Green")
	link("phpInterpSimpleCurly", "Yellow")
	link("phpComparison", "Orange")
	link("phpMethodsVar", "Aqua")
	link("phpMemberSelector", "Green")
	-- }}}
	-- php.vim: https://github.com/StanAngeloff/php.vim {{{
	link("phpParent", "Fg")
	link("phpNowDoc", "Green")
	link("phpFunction", "Green")
	link("phpMethod", "Green")
	link("phpClass", "Orange")
	link("phpSuperglobals", "Purple")
	-- }}}
	-- syn_end }}}
	-- syn_begin: ruby {{{
	-- builtin: https://github.com/vim-ruby/vim-ruby {{{
	link("rubyKeywordAsMethod", "Green")
	link("rubyInterpolation", "Yellow")
	link("rubyInterpolationDelimiter", "Yellow")
	link("rubyStringDelimiter", "Green")
	link("rubyBlockParameterList", "Blue")
	link("rubyDefine", "RedItalic")
	link("rubyModuleName", "Purple")
	link("rubyAccess", "Orange")
	link("rubyAttribute", "Yellow")
	link("rubyMacro", "RedItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: haskell {{{
	-- haskell-vim: https://github.com/neovimhaskell/haskell-vim {{{
	link("haskellBrackets", "Blue")
	link("haskellIdentifier", "Yellow")
	link("haskellAssocType", "Aqua")
	link("haskellQuotedType", "Aqua")
	link("haskellType", "Aqua")
	link("haskellDeclKeyword", "RedItalic")
	link("haskellWhere", "RedItalic")
	link("haskellDeriving", "PurpleItalic")
	link("haskellForeignKeywords", "PurpleItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: perl/pod {{{
	-- builtin: https://github.com/vim-perl/vim-perl {{{
	link("perlStatementPackage", "PurpleItalic")
	link("perlStatementInclude", "PurpleItalic")
	link("perlStatementStorage", "Orange")
	link("perlStatementList", "Orange")
	link("perlMatchStartEnd", "Orange")
	link("perlVarSimpleMemberName", "Aqua")
	link("perlVarSimpleMember", "Fg")
	link("perlMethod", "Green")
	link("podVerbatimLine", "Green")
	link("podCmdText", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: ocaml {{{
	-- builtin: https://github.com/rgrinberg/vim-ocaml {{{
	link("ocamlArrow", "Orange")
	link("ocamlEqual", "Orange")
	link("ocamlOperator", "Orange")
	link("ocamlKeyChar", "Orange")
	link("ocamlModPath", "Green")
	link("ocamlFullMod", "Green")
	link("ocamlModule", "Purple")
	link("ocamlConstructor", "Aqua")
	link("ocamlFuncWith", "Yellow")
	link("ocamlWith", "Yellow")
	link("ocamlModParam", "Fg")
	link("ocamlModParam1", "Fg")
	link("ocamlAnyVar", "Blue")
	link("ocamlPpxEncl", "Orange")
	link("ocamlPpxIdentifier", "Blue")
	link("ocamlSigEncl", "Orange")
	link("ocamlStructEncl", "Aqua")
	link("ocamlModParam1", "Blue")
	-- }}}
	-- syn_end }}}
	-- syn_begin: erlang {{{
	-- builtin: https://github.com/vim-erlang/vim-erlang-runtime {{{
	link("erlangAtom", "Aqua")
	link("erlangLocalFuncRef", "Green")
	link("erlangLocalFuncCall", "Green")
	link("erlangGlobalFuncRef", "Green")
	link("erlangGlobalFuncCall", "Green")
	link("erlangAttribute", "PurpleItalic")
	link("erlangPipe", "Orange")
	-- }}}
	-- syn_end }}}
	-- syn_begin: elixir {{{
	-- vim-elixir: https://github.com/elixir-editors/vim-elixir {{{
	link("elixirStringDelimiter", "Green")
	link("elixirKeyword", "Orange")
	link("elixirInterpolation", "Yellow")
	link("elixirInterpolationDelimiter", "Yellow")
	link("elixirSelf", "Purple")
	link("elixirPseudoVariable", "Purple")
	link("elixirModuleDefine", "PurpleItalic")
	link("elixirBlockDefinition", "RedItalic")
	link("elixirDefine", "RedItalic")
	link("elixirPrivateDefine", "RedItalic")
	link("elixirGuard", "RedItalic")
	link("elixirPrivateGuard", "RedItalic")
	link("elixirProtocolDefine", "RedItalic")
	link("elixirImplDefine", "RedItalic")
	link("elixirRecordDefine", "RedItalic")
	link("elixirPrivateRecordDefine", "RedItalic")
	link("elixirMacroDefine", "RedItalic")
	link("elixirPrivateMacroDefine", "RedItalic")
	link("elixirDelegateDefine", "RedItalic")
	link("elixirOverridableDefine", "RedItalic")
	link("elixirExceptionDefine", "RedItalic")
	link("elixirCallbackDefine", "RedItalic")
	link("elixirStructDefine", "RedItalic")
	link("elixirExUnitMacro", "RedItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: lisp {{{
	-- builtin: http://www.drchip.org/astronaut/vim/index.html#SYNTAX_LISP {{{
	link("lispAtomMark", "Green")
	link("lispKey", "Aqua")
	link("lispFunc", "OrangeItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: clojure {{{
	-- builtin: https://github.com/guns/vim-clojure-static {{{
	link("clojureMacro", "PurpleItalic")
	link("clojureFunc", "Aqua")
	link("clojureConstant", "Yellow")
	link("clojureSpecial", "RedItalic")
	link("clojureDefine", "RedItalic")
	link("clojureKeyword", "Orange")
	link("clojureVariable", "Blue")
	link("clojureMeta", "Yellow")
	link("clojureDeref", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: matlab {{{
	-- builtin: {{{
	link("matlabSemicolon", "Fg")
	link("matlabFunction", "RedItalic")
	link("matlabImplicit", "Green")
	link("matlabDelimiter", "Fg")
	link("matlabOperator", "Green")
	link("matlabArithmeticOperator", "Orange")
	link("matlabArithmeticOperator", "Orange")
	link("matlabRelationalOperator", "Orange")
	link("matlabRelationalOperator", "Orange")
	link("matlabLogicalOperator", "Orange")
	-- }}}
	-- syn_end }}}
	-- syn_begin: octave {{{
	-- vim-octave: https://github.com/McSinyx/vim-octave{{{
	link("octaveDelimiter", "Fg")
	link("octaveSemicolon", "Grey")
	link("octaveOperator", "Orange")
	link("octaveVariable", "YellowItalic")
	link("octaveVarKeyword", "YellowItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: sh/zsh {{{
	-- builtin: http://www.drchip.org/astronaut/vim/index.html#SYNTAX_SH {{{
	link("shRange", "Fg")
	link("shTestOpr", "Orange")
	link("shOption", "Aqua")
	link("bashStatement", "Orange")
	link("shOperator", "Orange")
	link("shQuote", "Green")
	link("shSet", "Orange")
	link("shSetList", "Blue")
	link("shSnglCase", "Orange")
	link("shVariable", "Blue")
	link("shVarAssign", "Orange")
	link("shCmdSubRegion", "Green")
	link("shCommandSub", "Orange")
	link("shFunction", "Green")
	link("shFunctionKey", "RedItalic")
	-- }}}
	-- syn_end }}}
	-- syn_begin: zsh {{{
	-- builtin: https://github.com/chrisbra/vim-zsh {{{
	link("zshOptStart", "PurpleItalic")
	link("zshOption", "Blue")
	link("zshSubst", "Yellow")
	link("zshFunction", "Green")
	link("zshDeref", "Blue")
	link("zshTypes", "Orange")
	link("zshVariableDef", "Blue")
	-- }}}
	-- syn_end }}}
	-- syn_begin: fish {{{
	-- vim-fish: https://github.com/georgewitteman/vim-fish {{{
	link("fishStatement", "Orange")
	link("fishLabel", "RedItalic")
	link("fishCommandSub", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: ps1 {{{
	-- vim-ps1: https://github.com/PProvost/vim-ps1 {{{
	link("ps1FunctionInvocation", "Aqua")
	link("ps1FunctionDeclaration", "Aqua")
	link("ps1InterpolationDelimiter", "Yellow")
	link("ps1BuiltIn", "Yellow")
	-- }}}
	-- syn_end }}}
	-- syn_begin: vim {{{
	highlight("vimCommentTitle", palette.grey1, palette.none, "bold")
	link("vimLet", "Orange")
	link("vimFunction", "Green")
	link("vimIsCommand", "Fg")
	link("vimUserFunc", "Green")
	link("vimFuncName", "Green")
	link("vimMap", "PurpleItalic")
	link("vimNotation", "Aqua")
	link("vimMapLhs", "Green")
	link("vimMapRhs", "Green")
	link("vimSetEqual", "Yellow")
	link("vimSetSep", "Fg")
	link("vimOption", "Aqua")
	link("vimUserAttrbKey", "Yellow")
	link("vimUserAttrb", "Green")
	link("vimAutoCmdSfxList", "Aqua")
	link("vimSynType", "Orange")
	link("vimHiBang", "Orange")
	link("vimSet", "Yellow")
	link("vimSetSep", "Grey")
	link("vimContinue", "Grey")
	-- syn_end }}}
	-- syn_begin: make {{{
	link("makeIdent", "Aqua")
	link("makeSpecTarget", "Yellow")
	link("makeTarget", "Blue")
	link("makeCommands", "Orange")
	-- syn_end }}}
	-- syn_begin: cmake {{{
	link("cmakeCommand", "Orange")
	link("cmakeKWconfigure_package_config_file", "Yellow")
	link("cmakeKWwrite_basic_package_version_file", "Yellow")
	link("cmakeKWExternalProject", "Aqua")
	link("cmakeKWadd_compile_definitions", "Aqua")
	link("cmakeKWadd_compile_options", "Aqua")
	link("cmakeKWadd_custom_command", "Aqua")
	link("cmakeKWadd_custom_target", "Aqua")
	link("cmakeKWadd_definitions", "Aqua")
	link("cmakeKWadd_dependencies", "Aqua")
	link("cmakeKWadd_executable", "Aqua")
	link("cmakeKWadd_library", "Aqua")
	link("cmakeKWadd_link_options", "Aqua")
	link("cmakeKWadd_subdirectory", "Aqua")
	link("cmakeKWadd_test", "Aqua")
	link("cmakeKWbuild_command", "Aqua")
	link("cmakeKWcmake_host_system_information", "Aqua")
	link("cmakeKWcmake_minimum_required", "Aqua")
	link("cmakeKWcmake_parse_arguments", "Aqua")
	link("cmakeKWcmake_policy", "Aqua")
	link("cmakeKWconfigure_file", "Aqua")
	link("cmakeKWcreate_test_sourcelist", "Aqua")
	link("cmakeKWctest_build", "Aqua")
	link("cmakeKWctest_configure", "Aqua")
	link("cmakeKWctest_coverage", "Aqua")
	link("cmakeKWctest_memcheck", "Aqua")
	link("cmakeKWctest_run_script", "Aqua")
	link("cmakeKWctest_start", "Aqua")
	link("cmakeKWctest_submit", "Aqua")
	link("cmakeKWctest_test", "Aqua")
	link("cmakeKWctest_update", "Aqua")
	link("cmakeKWctest_upload", "Aqua")
	link("cmakeKWdefine_property", "Aqua")
	link("cmakeKWdoxygen_add_docs", "Aqua")
	link("cmakeKWenable_language", "Aqua")
	link("cmakeKWenable_testing", "Aqua")
	link("cmakeKWexec_program", "Aqua")
	link("cmakeKWexecute_process", "Aqua")
	link("cmakeKWexport", "Aqua")
	link("cmakeKWexport_library_dependencies", "Aqua")
	link("cmakeKWfile", "Aqua")
	link("cmakeKWfind_file", "Aqua")
	link("cmakeKWfind_library", "Aqua")
	link("cmakeKWfind_package", "Aqua")
	link("cmakeKWfind_path", "Aqua")
	link("cmakeKWfind_program", "Aqua")
	link("cmakeKWfltk_wrap_ui", "Aqua")
	link("cmakeKWforeach", "Aqua")
	link("cmakeKWfunction", "Aqua")
	link("cmakeKWget_cmake_property", "Aqua")
	link("cmakeKWget_directory_property", "Aqua")
	link("cmakeKWget_filename_component", "Aqua")
	link("cmakeKWget_property", "Aqua")
	link("cmakeKWget_source_file_property", "Aqua")
	link("cmakeKWget_target_property", "Aqua")
	link("cmakeKWget_test_property", "Aqua")
	link("cmakeKWif", "Aqua")
	link("cmakeKWinclude", "Aqua")
	link("cmakeKWinclude_directories", "Aqua")
	link("cmakeKWinclude_external_msproject", "Aqua")
	link("cmakeKWinclude_guard", "Aqua")
	link("cmakeKWinstall", "Aqua")
	link("cmakeKWinstall_files", "Aqua")
	link("cmakeKWinstall_programs", "Aqua")
	link("cmakeKWinstall_targets", "Aqua")
	link("cmakeKWlink_directories", "Aqua")
	link("cmakeKWlist", "Aqua")
	link("cmakeKWload_cache", "Aqua")
	link("cmakeKWload_command", "Aqua")
	link("cmakeKWmacro", "Aqua")
	link("cmakeKWmark_as_advanced", "Aqua")
	link("cmakeKWmath", "Aqua")
	link("cmakeKWmessage", "Aqua")
	link("cmakeKWoption", "Aqua")
	link("cmakeKWproject", "Aqua")
	link("cmakeKWqt_wrap_cpp", "Aqua")
	link("cmakeKWqt_wrap_ui", "Aqua")
	link("cmakeKWremove", "Aqua")
	link("cmakeKWseparate_arguments", "Aqua")
	link("cmakeKWset", "Aqua")
	link("cmakeKWset_directory_properties", "Aqua")
	link("cmakeKWset_property", "Aqua")
	link("cmakeKWset_source_files_properties", "Aqua")
	link("cmakeKWset_target_properties", "Aqua")
	link("cmakeKWset_tests_properties", "Aqua")
	link("cmakeKWsource_group", "Aqua")
	link("cmakeKWstring", "Aqua")
	link("cmakeKWsubdirs", "Aqua")
	link("cmakeKWtarget_compile_definitions", "Aqua")
	link("cmakeKWtarget_compile_features", "Aqua")
	link("cmakeKWtarget_compile_options", "Aqua")
	link("cmakeKWtarget_include_directories", "Aqua")
	link("cmakeKWtarget_link_directories", "Aqua")
	link("cmakeKWtarget_link_libraries", "Aqua")
	link("cmakeKWtarget_link_options", "Aqua")
	link("cmakeKWtarget_precompile_headers", "Aqua")
	link("cmakeKWtarget_sources", "Aqua")
	link("cmakeKWtry_compile", "Aqua")
	link("cmakeKWtry_run", "Aqua")
	link("cmakeKWunset", "Aqua")
	link("cmakeKWuse_mangled_mesa", "Aqua")
	link("cmakeKWvariable_requires", "Aqua")
	link("cmakeKWvariable_watch", "Aqua")
	link("cmakeKWwrite_file", "Aqua")
	-- syn_end }}}
	-- syn_begin: json {{{
	-- builtin {{{
	link("jsonKeyword", "Green")
	link("jsonString", "Fg")
	link("jsonQuote", "Grey")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("jsonTSLabel", "jsonKeyword")
	link("jsonTSString", "jsonString")
	link("jsonTSStringEscape", "SpecialChar")
	if has("nvim-0.8") then
		link("@label.json", "jsonTSLabel")
		link("@string.json", "jsonTSString")
		link("@string.escape.json", "jsonTSStringEscape")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: yaml {{{
	-- builtin {{{
	link("yamlBlockMappingKey", "Green")
	link("yamlString", "Fg")
	link("yamlConstant", "OrangeItalic")
	link("yamlKeyValueDelimiter", "Grey")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("yamlTSField", "yamlBlockMappingKey")
	link("yamlTSString", "yamlString")
	link("yamlTSStringEscape", "SpecialChar")
	link("yamlTSBoolean", "yamlConstant")
	link("yamlTSConstBuiltin", "yamlConstant")
	if has("nvim-0.8") then
		link("@field.yaml", "yamlTSField")
		link("@string.yaml", "yamlTSString")
		link("@string.escape.yaml", "yamlTSStringEscape")
		link("@boolean.yaml", "yamlTSBoolean")
		link("@constant.builtin.yaml", "yamlTSConstBuiltin")
	end
	link("yamlKey", "yamlBlockMappingKey") -- stephpy/vim-yaml
	-- }}}
	-- syn_end }}}
	-- syn_begin: toml {{{
	-- builtin: https://github.com/cespare/vim-toml {{{
	highlight("tomlTable", palette.orange, palette.none, "bold")
	link("tomlKey", "Green")
	link("tomlString", "Fg")
	link("tomlDate", "Special")
	link("tomlBoolean", "Aqua")
	link("tomlTableArray", "tomlTable")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	link("tomlTSProperty", "tomlKey")
	link("tomlTSString", "tomlString")
	if has("nvim-0.8") then
		link("@property.toml", "tomlTSProperty")
		link("@string.toml", "tomlTSString")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: gitcommit {{{
	-- builtin {{{
	link("gitcommitSummary", "Green")
	link("gitcommitUntracked", "Grey")
	link("gitcommitDiscarded", "Grey")
	link("gitcommitSelected", "Grey")
	link("gitcommitUnmerged", "Grey")
	link("gitcommitOnBranch", "Grey")
	link("gitcommitArrow", "Grey")
	link("gitcommitFile", "Green")
	-- }}}
	-- nvim-treesitter/nvim-treesitter {{{
	if has("nvim-0.8") then
		link("@text.gitcommit", "TSNone")
	end
	-- }}}
	-- syn_end }}}
	-- syn_begin: dosini {{{
	highlight("dosiniHeader", palette.red, palette.none, "bold")
	link("dosiniLabel", "Yellow")
	link("dosiniValue", "Green")
	link("dosiniNumber", "Green")
	-- syn_end }}}
	-- syn_begin: help {{{
	highlight("helpNote", palette.purple, palette.none, "bold")
	highlight("helpHeadline", palette.red, palette.none, "bold")
	highlight("helpHeader", palette.orange, palette.none, "bold")
	highlight("helpURL", palette.green, palette.none, "underline")
	highlight("helpHyperTextEntry", palette.yellow, palette.none, "bold")
	link("helpHyperTextJump", "Yellow")
	link("helpCommand", "Aqua")
	link("helpExample", "Green")
	link("helpSpecial", "Blue")
	link("helpSectionDelim", "Grey")
	-- syn_end }}}
	-- syn_begin: neotest-summary {{{
	-- https://github.com/nvim-neotest/neotest
	if has("nvim") then
		link("NeotestNamespace", "Purple")
		link("NeotestFile", "Aqua")
		link("NeotestDir", "Directory")
		link("NeotestIndent", "NonText")
		highlight("NeotestExpandMarker", palette.bg5, palette.none)
		link("NeotestAdapterName", "Title")
		link("NeotestMarked", "Orange")
		link("NeotestTarget", "Red")
	end
	-- syn_end }}}
	-- syn_begin: mason {{{
	-- https://github.com/williamboman/mason.nvim
	highlight("MasonHeader", palette.bg0, palette.green, "bold")
	highlight("MasonHeaderSecondary", palette.bg0, palette.orange, "bold")
	link("MasonHighlight", "Green")
	link("MasonHighlightSecondary", "Yellow")
	highlight("MasonHighlightBlock", palette.bg0, palette.aqua)
	highlight("MasonHighlightBlockBold", palette.bg0, palette.aqua, "bold")
	highlight("MasonHighlightBlockSecondary", palette.bg0, palette.yellow)
	highlight("MasonHighlightBlockBoldSecondary", palette.bg0, palette.yellow, "bold")
	highlight("MasonMuted", palette.grey0, palette.none)
	highlight("MasonMutedBlock", palette.bg0, palette.grey0)
	-- syn_end }}}
	-- }}}

	-- (modeline vim của upstream bỏ ở đây)

	return groups
end
