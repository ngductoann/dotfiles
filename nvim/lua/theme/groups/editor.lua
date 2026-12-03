-- Giao diện: cửa sổ, float, con trỏ, tìm kiếm, thanh, thông báo, spell, diff, popup menu, statuscolumn, quickfix
return function(p, u)
	local link, curl, bar, blend = u.link, u.curl, u.bar, u.blend
	return {
		-- giao diện
		Normal = { fg = p.base05, bg = p.base00 },
		NormalNC = link("Normal"),
		MsgArea = { fg = p.base05 },
		MsgSeparator = { fg = p.base04 },
		NormalFloat = link("Normal"),
		FloatBorder = { fg = p.base03 },
		FloatTitle = link("Title"),
		FloatFooter = link("NonText"),
		Cursor = { fg = p.base00, bg = p.base05 },
		lCursor = link("Cursor"),
		CursorIM = link("Cursor"),
		TermCursor = link("Cursor"),
		CursorLine = { bg = blend(p.base01, p.base00, 0.6) },
		CursorColumn = link("CursorLine"),
		ColorColumn = { bg = p.base01 },
		Visual = { bg = p.base01 },
		MatchParen = { bg = p.base02 },
		Search = { fg = p.base01, bg = p.base0A },
		CurSearch = link("Search"),
		IncSearch = { fg = p.base01, bg = p.base09 },
		Substitute = { fg = p.base01, bg = p.base0A },
		Conceal = { fg = p.base0D },
		Directory = { fg = p.base0D },
		Title = { fg = u.title },
		-- Lệch tinted-nvim (base01): base01 là màu nền lớp, làm chữ thì gần như chìm (one-black: trùng nền)
		NonText = { fg = u.faint },
		EndOfBuffer = link("NonText"),
		SpecialKey = { fg = p.base03 },
		Whitespace = link("NonText"), -- vạch thụt lề (config/indent.lua), tab, trail
		Folded = { fg = p.base03 },
		WinSeparator = { fg = p.base02 },
		VertSplit = link("WinSeparator"),
		-- thanh: kiểu rice (tinted-nvim: StatusLine base05 trên base02)
		StatusLine = { fg = p.base04, bg = bar },
		StatusLineNC = { fg = p.base03, bg = bar },
		WinBar = { fg = p.base05 },
		WinBarNC = { fg = p.base04 },
		TabLine = { fg = p.base04, bg = bar },
		TabLineFill = { fg = p.base03, bg = bar },
		TabLineSel = { fg = p.base0B, bg = bar },
		-- thông báo
		Error = { fg = u.err },
		ErrorMsg = { fg = u.err },
		WarningMsg = { fg = u.warn },
		ModeMsg = { fg = p.base0B },
		MoreMsg = { fg = p.base0B },
		OkMsg = { fg = p.base0B },
		Question = { fg = p.base0D },
		StderrMsg = link("ErrorMsg"),
		StdoutMsg = link("MsgArea"),
		WildMenu = { fg = p.base08, bg = p.base0A },
		Underlined = { fg = p.base0D },
		Ignore = link("NonText"),
		-- spell, diff
		SpellBad = curl(u.err),
		SpellCap = curl(p.base09),
		SpellLocal = curl(p.base09),
		SpellRare = curl(p.base09),
		DiffAdd = { bg = blend(p.base0B, p.base00, 0.75) },
		-- cùng sắc DiffText nhưng nhạt hơn (dòng sửa / chữ sửa); không dùng base01 => trùng Visual, chọn chữ trong dòng sửa bị vô hình
		DiffChange = { bg = blend(p.base0D, p.base00, 0.9) },
		DiffDelete = { fg = u.faint, bg = blend(p.base08, p.base00, 0.9) },
		DiffText = { bg = blend(p.base0D, p.base00, 0.75) },
		DiffTextAdd = link("DiffAdd"),
		Added = { fg = p.base0B },
		Changed = { fg = p.base0E },
		Removed = { fg = p.base08 },
		-- popup menu
		Pmenu = { fg = p.base05, bg = p.base00 },
		PmenuSel = { bg = u.sel }, -- dòng chọn của blink, như mục chọn của mini.pick (tinted-nvim: base01)
		PmenuKind = link("Pmenu"),
		PmenuKindSel = link("PmenuSel"),
		PmenuExtra = link("Pmenu"),
		PmenuExtraSel = link("PmenuSel"),
		PmenuSbar = { bg = p.base02 },
		PmenuThumb = { bg = p.base02 },
		PmenuBorder = link("FloatBorder"),
		ComplMatchIns = {},
		SnippetTabstop = link("Visual"),
		SnippetTabstopActive = link("SnippetTabstop"),
		-- statuscolumn
		SignColumn = { fg = p.base04 },
		FoldColumn = link("LineNr"),
		LineNr = { fg = p.base02 },
		LineNrAbove = link("LineNr"),
		LineNrBelow = link("LineNr"),
		CursorLineNr = link("LineNr"),
		-- quickfix kiểu Trouble (extmark của config/quickfix.lua)
		QuickFixLine = { bg = u.sel, bold = true },
		qfFileName = { fg = p.base0D, bold = true }, -- tiêu đề nhóm: tên file · thư mục · số mục
		qfDir = { fg = p.base03 },
		qfCount = { fg = p.base05, bg = p.base02 },
		qfIndent = link("LineNr"), -- cây ├╴ └╴ │
		qfLineNr = { fg = p.base03 }, -- [dòng, cột]
		qfSource = { fg = p.base03 }, -- nguồn (mã lỗi) của diagnostic
		qfContext = { fg = p.base03 }, -- output build không khớp errorformat
		qfTag = { fg = p.base0E }, -- [Function] / [ref]… đầu nội dung (symbols, <leader>cS)
		QfBarLabel = { fg = p.base00, bg = p.base0D, bold = true },
		QfBarTitle = { fg = p.base04 },
		TaskOk = { fg = p.base00, bg = p.base0B, bold = true }, -- winbar terminal run file (config/tasks.lua)
		TaskFail = { fg = p.base00, bg = p.base08, bold = true },
		qfError = { fg = p.base08, bold = true },
		qfWarning = { fg = p.base09, bold = true },
		qfInfo = { fg = p.base0A, bold = true },
		qfNote = { fg = p.base0D, bold = true },
	}
end
