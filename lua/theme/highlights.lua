-- Giao diện chung cho mọi palette.
-- Chỉ dùng tên màu đã giải (`c`: palette + vai trò ở lua/theme/init.lua), không ghi hex. Giá trị: bảng của
-- nvim_set_hl, hoặc chuỗi = link.
local M = {}
local blend = require("theme").blend

function M.custom(c, base, foreground)
	local g, float_bg = {}, c.bg_float
	local function chip(color, bg) return { fg = blend(color, c.fg, 0.78), bg = blend(color, bg, 0.12), bold = true } end

	-- Statusline: mode và vị trí đậm nhất, nền nhạt dần về đường dẫn ở giữa.
	local context_bg, diag_bg = float_bg, c.bg_inactive
	g.Normal = { fg = c.fg, bg = c.bg }
	g.NormalNC = "Normal"
	g.IblIndent = { fg = blend(c.fg, c.bg, 0.16), nocombine = true }
	g.IblScope = { fg = blend(c.fg, c.bg, 0.34), nocombine = true }
	g.StatusLine = { fg = c.fg, bg = c.bg }
	g.MiniStatuslineFilename = "StatusLine"
	g.StlMuted = { fg = c.fg_secondary, bg = c.bg }
	g.StlContext = { fg = c.fg_secondary, bg = context_bg }
	g.StlDiagnostics = { bg = diag_bg }
	g.StlAdd = { fg = c.added, bg = context_bg }
	g.StlChange = { fg = c.changed, bg = context_bg }
	g.StlDelete = { fg = c.removed, bg = context_bg }
	for label, color in pairs({ E = c.error, W = c.warn, I = c.info, H = c.hint }) do
		g["StlDiag" .. label] = { fg = color, bg = diag_bg }
	end
	g.StlRec = { fg = c.error, bg = c.bg, bold = true }

	-- Cửa sổ nổi, picker và completion dùng chung một tầng nền.
	g.NormalFloat = { fg = c.fg, bg = float_bg }
	g.FloatBorder = { fg = c.border, bg = float_bg }
	g.Pmenu = "NormalFloat"
	g.MiniNotifyNormal = "NormalFloat"
	g.MiniNotifyBorder = "FloatBorder"
	g.MiniNotifyTitle = "FloatTitle"
	g.MiniClueBorder = "FloatBorder"
	g.MiniClueTitle = "FloatTitle"
	g.MiniClueDescSingle = "NormalFloat"
	g.MiniClueDescGroup = { fg = c.fg_secondary }
	g.MiniClueNextKey = { fg = c.accent, bold = true }
	g.MiniClueNextKeyWithPostkeys = { fg = c.hint, bold = true }
	g.MiniClueSeparator = { fg = c.fg_muted }
	g.CursorLine = { bg = c.bg_line }
	g.PmenuSel = { fg = c.fg_emphasis, bg = c.bg_selected, bold = true }
	g.WildMenu = "PmenuSel"

	-- Picker: làm nổi query và kết quả hiện tại, giảm độ đậm của viền và footer.
	g.MiniPickNormal = "NormalFloat"
	g.MiniPickBorder = { fg = blend(c.border, float_bg, 0.6), bg = float_bg }
	g.MiniPickBorderBusy = { fg = c.accent, bg = float_bg }
	g.MiniPickMatchCurrent = { bg = c.bg_selected }
	g.MiniPickMatchMarked = "Visual"
	g.MiniPickMatchRanges = { fg = c.accent, bold = true }
	g.MiniPickPrompt = "NormalFloat"
	g.MiniPickPromptPrefix = "FloatTitle"
	g.MiniPickPromptCaret = "MiniPickPromptPrefix"
	g.MiniPickHeader = "FloatTitle"
	g.MiniPickBorderText = { fg = c.fg_secondary, bg = float_bg }
	g.MiniPickPreviewLine = "CursorLine"
	g.MiniPickPreviewRegion = "IncSearch"
	g.PmenuSbar = { bg = float_bg }
	g.PmenuThumb = { bg = c.fg_muted }

	-- Chip mức E/W/I/H và nhãn comment dùng nền pha từ màu chữ.
	local sev = { Error = c.error, Warn = c.warn, Info = c.info, Hint = c.hint }
	local function annotation(color) return { fg = blend(color, c.comment, 0.52), bold = true } end
	for tag, color in pairs({
		Fixme = c.error,
		Todo = c.accent,
		Hack = c.hint,
		Warn = c.warn,
		Perf = c.info,
		Note = c.info,
		Test = c.added,
	}) do
		g["MiniHipatterns" .. tag] = annotation(color)
	end
	g.Todo = "MiniHipatternsTodo"
	g["@comment.todo"] = "MiniHipatternsTodo"
	g["@comment.note"] = "MiniHipatternsNote"
	g["@comment.warning"] = "MiniHipatternsWarn"
	g["@comment.error"] = "MiniHipatternsFixme"

	-- Quickfix (config/quickfix.lua): header file ảo (tên đậm, thư mục mờ, đếm theo mức), vị trí mờ,
	-- mức = chip; winbar tóm tắt; mục hiện tại nền accent nhạt
	g.QfFileName = { fg = c.fg, bold = true }
	g.QfDir = { fg = c.fg_muted }
	g.QfCount = { fg = c.fg_muted }
	g.QfPosition = { fg = c.fg_muted }
	g.QfContinue = { fg = c.fg_muted }
	g.QfSource = { fg = c.fg_muted }
	g.QfTitle = { fg = c.accent, bold = true }
	g.QfWinBar = { fg = c.fg_muted, bg = c.bg }
	g.QuickFixLine = { bg = blend(c.accent, c.bg, 0.15) }
	for name, color in pairs(sev) do
		g["Qf" .. name] = chip(color, c.bg)
		g["QfCount" .. name] = { fg = color, bold = true }
	end

	-- Diagnostic (config/diagnostic.lua)
	for name, color in pairs(sev) do
		g["Diagnostic" .. name] = { fg = color }
		g["DiagnosticUnderline" .. name] = { sp = color, undercurl = true }
		g["DiagnosticSign" .. name] = chip(color, c.bg)
		g["DiagnosticChip" .. name] = chip(color, c.bg) -- virtual text
		g["DiagnosticVirtualText" .. name] = { fg = blend(color, c.fg, 0.75) }
		g["DiagnosticNum" .. name] = { fg = color, bold = true } -- số dòng có diagnostic
		g["DiagnosticFloating" .. name] = "NormalFloat" -- message float chữ thường, chỉ chip có màu
		g["DiagnosticFloatChip" .. name] = chip(color, float_bg)
	end
	g.DiagnosticVirtualTextMore = { fg = c.fg_muted }
	g.DiagnosticFloatSource = { fg = c.fg_muted }
	-- Tiêu đề float dùng chung: diagnostic, hover, signature (config/ui.lua)
	g.FloatTitle = { fg = c.accent, bg = float_bg, bold = true }
	g.DiagnosticFloatTitle = "FloatTitle"
	g.NeotestPassed = { fg = c.added }
	g.NeotestFailed = "DiagnosticError"
	g.NeotestRunning = "DiagnosticWarn"
	g.NeotestWatching = "DiagnosticInfo"
	g.NeotestSkipped = { fg = c.fg_muted }
	g.NeotestUnknown = "NeotestSkipped"
	-- Icon lấy tông từ preset hoặc màu cú pháp tương ứng.
	local kind_fallback = {
		Text = false,
		Method = "Function",
		Function = "Function",
		Constructor = "Function",
		Field = "@variable.member",
		Variable = "Identifier",
		Property = "@property",
		Class = "Type",
		Interface = "Type",
		Struct = "Type",
		Enum = "Type",
		TypeParameter = "Type",
		Module = "@module",
		Unit = "Number",
		Value = "Number",
		Constant = "Constant",
		EnumMember = "Constant",
		Keyword = "Keyword",
		Operator = "Operator",
		Snippet = "Macro",
		Color = "Special",
		File = "Directory",
		Folder = "Directory",
		Reference = "Special",
		Event = "Special",
	}
	for kind, fallback in pairs(kind_fallback) do
		local group = "BlinkCmpKind" .. kind
		local color = (base[group] and foreground(group)) or (fallback and foreground(fallback))
		g[group] = { fg = color and blend(color, c.fg_secondary, 0.45) or c.fg_muted }
	end
	g.BlinkCmpKind = { fg = c.fg_secondary }
	g.BlinkCmpMenu = "NormalFloat"
	g.BlinkCmpMenuBorder = "BlinkCmpMenu"
	g.BlinkCmpMenuSelection = { bg = c.bg_selected }
	g.BlinkCmpScrollBarGutter = "BlinkCmpMenu"
	g.BlinkCmpScrollBarThumb = { bg = blend(c.fg_secondary, float_bg, 0.35) }
	g.BlinkCmpLabel = { fg = c.fg }
	g.BlinkCmpLabelMatch = { fg = c.accent, bold = true }
	g.BlinkCmpLabelDetail = { fg = c.fg_muted }
	g.BlinkCmpLabelDescription = "BlinkCmpLabelDetail"
	g.BlinkCmpLabelDeprecated = { fg = c.fg_muted, strikethrough = true }
	g.BlinkCmpSource = { fg = c.fg_muted }
	g.BlinkCmpGhostText = { fg = c.fg_muted, italic = true }
	local doc_bg = blend(c.fg, float_bg, 0.045)
	g.BlinkCmpDoc = { fg = c.fg, bg = doc_bg }
	g.BlinkCmpDocBorder = "BlinkCmpDoc"
	g.BlinkCmpDocSeparator = { fg = c.fg_faint, bg = doc_bg }
	g.BlinkCmpSignatureHelp = "BlinkCmpDoc"
	g.BlinkCmpSignatureHelpBorder = "BlinkCmpSignatureHelp"
	g.BlinkCmpSignatureHelpActiveParameter = { fg = c.accent, bold = true, underline = true }

	-- Tabline buffer (plugins/mini-tabline.lua) giống status bar tmux (scripts/themes.lua) ngay bên dưới: nền editor,
	-- buffer hiện tại = khối bg_raised chữ đậm (= window hiện tại), buffer khác chữ mờ; đã sửa => chữ màu changed.
	-- Ghi đè MiniTabline* của groups/ (vscode.nvim không có, theme khác mỗi cái một kiểu) => mọi theme cùng một dòng.
	g.MiniTablineFill = { bg = c.bg }
	g.MiniTablineCurrent = { fg = c.fg, bg = c.bg_raised, bold = true }
	g.MiniTablineVisible = { fg = c.fg_secondary, bg = c.bg }
	g.MiniTablineHidden = { fg = c.fg_muted, bg = c.bg }
	g.MiniTablineModifiedCurrent = { fg = c.changed, bg = c.bg_raised, bold = true }
	g.MiniTablineModifiedVisible = { fg = c.changed, bg = c.bg }
	g.MiniTablineModifiedHidden = { fg = blend(c.changed, c.fg_muted, 0.75), bg = c.bg }
	g.MiniTablineTrunc = "MiniTablineHidden"
	g.MiniTablineTabpagesection = chip(c.mode_normal, c.bg)

	-- Viền split mờ, kết hợp với nền riêng của split không focus.
	g.WinSeparator = { fg = c.bg_raised }
	-- Gutter và ký hiệu khoảng trắng giữ nền của cửa sổ.
	g.SignColumn = { fg = c.fg_muted }
	g.CursorLineSign = "SignColumn"
	g.LineNr = { fg = c.fg_muted }
	g.LineNrAbove = "LineNr"
	g.LineNrBelow = "LineNr"
	g.NonText = { fg = c.fg_faint }
	g.Whitespace = "NonText"
	-- Git: chung màu cho statusline, gutter, diff và Oil.
	for _, change in ipairs({
		{ "Add", "Added", "plus", c.added, c.bg_diff_add },
		{ "Change", "Changed", "delta", c.changed, c.bg_diff_change },
		{ "Delete", "Removed", "minus", c.removed, c.bg_diff_delete },
	}) do
		local kind, text, capture, fg, bg = unpack(change)
		g[text] = { fg = fg }
		g["Diff" .. kind] = { bg = bg }
		g["diff" .. text] = text
		g["@diff." .. capture] = text
		g["GitSigns" .. kind] = text
		g["GitSigns" .. kind .. "Nr"] = text
		g["GitSigns" .. kind .. "Ln"] = "Diff" .. kind
	end
	g.DiffText = { bg = c.bg_diff_text }
	g.GitSignsChangedelete = "GitSignsChange"
	g.GitSignsTopdelete = "GitSignsDelete"
	g.GitSignsUntracked = "GitSignsAdd"

	-- Số dòng hiện tại và con trỏ cùng màu với mode trên statusline.
	local mode_colors = {
		Normal = c.mode_normal,
		Insert = c.mode_insert,
		Visual = c.mode_visual,
		Replace = c.mode_replace,
		Command = c.mode_command,
		Other = c.mode_other,
	}
	for mode, color in pairs(mode_colors) do
		g["MiniStatuslineMode" .. mode] = chip(color, c.bg)
		g["CursorLineNr" .. mode] = { fg = color, bold = true }
		g["Cursor" .. mode] = { fg = c.bg, bg = color }
	end
	-- Vùng chọn nhuộm màu mode visual (cùng tông con trỏ/số dòng/khối mode), chữ giữ màu syntax
	g.Visual = { bg = c.bg_selection }
	g.VisualNOS = { bg = blend(mode_colors.Visual, c.bg, 0.14) }
	-- Kết quả tìm hiện tại có nền rõ hơn các kết quả còn lại.
	g.Search = { bg = c.bg_search_match }
	g.CurSearch = { fg = c.fg_emphasis, bg = c.bg_search_current, bold = true }
	g.IncSearch = "CurSearch"
	g.Substitute = "CurSearch"
	-- Inlay hint (<leader>uh): chip mờ nghiêng, cùng kiểu chip diagnostic => tách khỏi code
	g.LspInlayHint = { fg = c.fg_muted, italic = true }
	-- Fold đóng (config/ui.lua foldtext): dòng đầu giữ màu syntax, không nền; chip số dòng cuối dòng
	g.Folded = { fg = c.fg_muted }
	g.UserFoldCount = { fg = c.fg_muted, bg = blend(c.fg_muted, c.bg, 0.15), italic = true }
	g.CursorLineNr = "CursorLineNrNormal"

	-- Nền reference giữ nguyên màu cú pháp; chỗ ghi có gạch chân.
	g.LspReferenceText = { bg = c.bg_line }
	g.LspReferenceRead = "LspReferenceText"
	g.LspReferenceWrite = { bg = c.bg_line, underline = true }
	-- Ngoặc khớp: gạch chân đậm thay vì khối nền
	g.MatchParen = { fg = c.accent, bold = true, underline = true }
	-- Code không dùng: mờ hẳn, không gạch chân; deprecated: gạch ngang
	g.DiagnosticUnnecessary = { fg = c.fg_muted }
	g.DiagnosticDeprecated = { strikethrough = true }

	-- Markdown (conceallevel=2 ở config/autocmds.lua): heading đậm, H1 accent; code inline = chip nền nhạt;
	-- quote nghiêng mờ; marker list/heading màu accent nhạt; link gạch chân
	local heading = { c.accent, c.fg_emphasis, c.fg_emphasis, c.fg_bright, c.fg_bright, c.fg_secondary }
	for i, color in ipairs(heading) do
		g["@markup.heading." .. i] = { fg = color, bold = true }
		g["@markup.heading." .. i .. ".marker"] = { fg = blend(c.accent, c.bg, 0.5) }
	end
	g["@markup.strong"] = { fg = c.fg_emphasis, bold = true }
	g["@markup.italic"] = { italic = true }
	g["@markup.strikethrough"] = { fg = c.fg_muted, strikethrough = true }
	g["@markup.raw"] = { fg = c.fg_bright, bg = blend(c.fg_muted, c.bg, 0.15) }
	g["@markup.raw.block"] = { fg = c.fg }
	g["@markup.quote"] = { fg = c.fg_secondary, italic = true }
	g["@markup.list"] = { fg = c.accent }
	g["@markup.list.checked"] = { fg = c.added }
	g["@markup.list.unchecked"] = { fg = c.fg_muted }
	g["@markup.link"] = { fg = c.fg_muted }
	g["@markup.link.label"] = { fg = c.accent, underline = true }
	g["@markup.link.url"] = { fg = c.fg_muted, italic = true }

	-- Oil (plugins/oil.lua): thư mục accent đậm, file chữ thường, dotfile mờ; meta (size/mtime) rất mờ
	local dim = function(color, t) return blend(color, c.bg, t) end
	g.OilDir = { fg = c.accent, bold = true }
	g.OilDirIcon = { fg = dim(c.accent, 0.7) }
	g.OilDirHidden = { fg = dim(c.accent, 0.55) }
	g.OilFile = { fg = c.fg }
	g.OilFileHidden = { fg = c.fg_muted }
	g.OilHidden = "OilFileHidden"
	g.OilLink = { fg = c.info }
	g.OilLinkHidden = { fg = dim(c.info, 0.6) }
	g.OilLinkTarget = { fg = c.fg_muted, italic = true }
	g.OilLinkTargetHidden = "OilLinkTarget"
	g.OilOrphanLink = { fg = c.error }
	g.OilOrphanLinkHidden = { fg = dim(c.error, 0.6) }
	g.OilOrphanLinkTarget = { fg = c.error, italic = true }
	g.OilOrphanLinkTargetHidden = "OilOrphanLinkTarget"
	g.OilSocket = { fg = c.hint }
	g.OilSocketHidden = { fg = dim(c.hint, 0.6) }
	g.OilEmpty = { fg = c.fg_muted, italic = true }
	g.OilMeta = { fg = c.fg_muted }
	g.OilTitleDir = { fg = c.fg_muted, bg = float_bg }
	-- Cửa sổ xác nhận thay đổi: động từ cùng màu git
	g.OilCreate = { fg = c.added, bold = true }
	g.OilDelete = { fg = c.removed, bold = true }
	g.OilMove = { fg = c.changed, bold = true }
	g.OilCopy = { fg = c.changed, bold = true }
	g.OilChange = { fg = c.warn, bold = true }
	g.OilRestore = { fg = c.added, bold = true }
	g.OilPurge = { fg = c.error, bold = true }
	g.OilTrash = { fg = c.removed, bold = true }
	g.OilTrashSourcePath = { fg = c.fg_muted }
	-- Git status: index (đã stage) = added, working tree = changed; untracked hint, xoá removed, ignored rất mờ
	g.OilGitStatusIndex = { fg = c.added, bold = true }
	g.OilGitStatusWorkingTree = { fg = c.changed, bold = true }
	g.OilGitStatusIndexDeleted = { fg = c.removed, bold = true }
	g.OilGitStatusWorkingTreeDeleted = { fg = c.removed, bold = true }
	g.OilGitStatusWorkingTreeUntracked = { fg = c.hint, bold = true }
	g.OilGitStatusIndexUnmerged = { fg = c.error, bold = true }
	g.OilGitStatusWorkingTreeUnmerged = { fg = c.error, bold = true }
	g.OilGitStatusIndexIgnored = { fg = c.fg_faint }
	g.OilGitStatusWorkingTreeIgnored = { fg = c.fg_faint }

	-- Winbar (config/winbar.lua, chỉ khi có >= 2 split file): split đang focus chữ sáng, split khác mờ
	g.WinBar = { fg = c.fg_secondary, bg = c.bg, bold = true }
	g.WinBarNC = { fg = c.fg_muted, bg = c.bg }
	-- Starter (plugins/mini-starter.lua): tiêu đề accent, dòng phụ mờ, phím tắt = chữ đầu màu accent
	-- Logo: gradient accent → hint từ trên xuống
	for i = 1, 6 do
		g["MiniStarterArt" .. i] = { fg = blend(c.accent, c.hint, 1 - (i - 1) / 5) }
	end
	g.MiniStarterTitle = { fg = c.fg_emphasis, bold = true }
	g.MiniStarterHeader = { fg = c.fg_muted }
	g.MiniStarterSection = { fg = c.accent, bold = true }
	g.MiniStarterItem = { fg = c.fg_secondary }
	g.MiniStarterItemPrefix = { fg = c.accent, bold = true }
	g.MiniStarterItemBullet = { fg = c.fg_faint }
	g.MiniStarterCurrent = { fg = c.fg_emphasis, bold = true }
	g.MiniStarterQuery = { fg = c.warn, bold = true }
	g.MiniStarterInactive = { fg = c.fg_faint }
	g.MiniStarterDir = { fg = c.fg_muted }
	g.MiniStarterFooter = { fg = c.fg_muted }
	return g
end

-- Nền split file không focus (namespace riêng, gắn từng cửa sổ ở config/autocmds.lua): pha nhẹ về phía nền
-- popup. Không dùng NormalNC global: nó tô cả float không focus (hover, notify, preview picker).
function M.inactive(c)
	return {
		Normal = { fg = c.fg, bg = c.bg_inactive },
		WinBarNC = { fg = c.fg_muted, bg = c.bg_inactive },
	}
end

return M
