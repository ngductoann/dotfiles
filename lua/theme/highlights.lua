-- Phần dùng chung mọi theme, ngoài highlight gốc ở lua/theme/groups/: group riêng của config.
-- Chỉ dùng tên màu đã giải (`c`: palette + vai trò ở lua/theme/init.lua), không ghi hex. Giá trị: bảng của
-- nvim_set_hl, hoặc chuỗi = link.
local M = {}

-- Group riêng của config này (không theme nào có), áp sau cùng với mọi theme kể cả theme dùng highlight gốc
-- (lua/theme/groups/). `hl(name)`: highlight đã áp (theo link) => chữ trên statusline nằm cùng nền section.
function M.custom(c, hl)
	local g = {}
	local devinfo, filename = hl("MiniStatuslineDevinfo").bg, hl("MiniStatuslineFilename").bg
	-- Số dòng git +~- (section devinfo), diagnostic E/W/I/H (section filename), chip ghi macro
	g.StlAdd = { fg = c.added, bg = devinfo }
	g.StlChange = { fg = c.changed, bg = devinfo }
	g.StlDelete = { fg = c.removed, bg = devinfo }
	for suffix, color in pairs({ E = c.error, W = c.warn, I = c.info, H = c.hint }) do
		g["StlDiag" .. suffix] = { fg = color, bg = filename, bold = true }
	end
	g.StlRec = { fg = c.bg, bg = c.error, bold = true }

	-- Chip mức E/W/I/H: chữ màu mức đậm trên nền pha nhạt của chính màu đó (sign, virtual text, quickfix, float)
	local blend = require("theme").blend
	local hex = function(n) return n and ("#%06x"):format(n) end
	local float_bg = hex(hl("NormalFloat").bg) or c.bg
	local sev = { Error = c.error, Warn = c.warn, Info = c.info, Hint = c.hint }
	local chip = function(color, bg) return { fg = color, bg = blend(color, bg, 0.2), bold = true } end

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
		g["DiagnosticChip" .. name] = chip(color, c.bg) -- virtual text
		g["DiagnosticVirtualText" .. name] = { fg = blend(color, c.bg, 0.75) }
		g["DiagnosticNum" .. name] = { fg = color, bold = true } -- số dòng có diagnostic
		g["DiagnosticFloating" .. name] = "NormalFloat" -- message float chữ thường, chỉ chip có màu
		g["DiagnosticFloatChip" .. name] = chip(color, float_bg)
	end
	g.DiagnosticVirtualTextMore = { fg = c.fg_muted }
	g.DiagnosticFloatSource = { fg = c.fg_muted }
	-- Tiêu đề float dùng chung: diagnostic, hover, signature (config/ui.lua)
	g.FloatTitle = { fg = c.accent, bg = float_bg, bold = true }
	g.DiagnosticFloatTitle = "FloatTitle"
	-- Tag nguồn [LSP] [SNIP]... (plugins/blink.lua): mỗi nguồn một màu, nguồn lạ => BlinkCmpSource mờ
	g.BlinkCmpSourceLSP = { fg = c.accent }
	g.BlinkCmpSourceSNIP = "Macro" -- cùng màu kind snip
	g.BlinkCmpSourceBUF = { fg = c.fg_muted }
	g.BlinkCmpSourcePATH = "Directory"
	g.BlinkCmpSourceCMD = { fg = c.mode_command }
	g.BlinkCmpKindCopilot = "DiagnosticHint"

	-- Tabline buffer (plugins/mini-tabline.lua) giống status bar tmux (scripts/themes.lua) ngay bên dưới: nền editor,
	-- buffer hiện tại = khối bg_raised chữ đậm (= window hiện tại), buffer khác chữ mờ; đã sửa => chữ màu changed.
	-- Ghi đè MiniTabline* của groups/ (vscode.nvim không có, theme khác mỗi cái một kiểu) => mọi theme cùng một dòng.
	g.MiniTablineFill = { bg = c.bg }
	g.MiniTablineCurrent = { fg = c.fg, bg = c.bg_raised, bold = true }
	g.MiniTablineVisible = { fg = c.fg_secondary, bg = c.bg }
	g.MiniTablineHidden = { fg = c.fg_muted, bg = c.bg }
	g.MiniTablineModifiedCurrent = { fg = c.changed, bg = c.bg_raised, bold = true }
	g.MiniTablineModifiedVisible = { fg = c.changed, bg = c.bg }
	g.MiniTablineModifiedHidden = { fg = require("theme").blend(c.changed, c.bg, 0.6), bg = c.bg }
	g.MiniTablineTrunc = "MiniTablineHidden"
	g.MiniTablineTabpagesection = { fg = c.bg, bg = c.mode_normal, bold = true } -- = khối session của tmux

	-- Phân tách dùng chung mọi theme: viền cửa sổ và gạch cuối statuscolumn (config/options.lua) cùng group
	g.WinSeparator = { fg = c.border }
	-- Gutter phẳng: bỏ nền riêng của theme (vd. gruvbox tô cột sign bg1) => cùng nền code, chỉ gạch mỏng phân tách
	local gutter = { "SignColumn", "LineNr", "LineNrAbove", "LineNrBelow", "CursorLineNr", "CursorLineSign" }
	for _, kind in ipairs({ "Add", "Change", "Delete", "Changedelete", "Topdelete", "Untracked" }) do
		gutter[#gutter + 1] = "GitSigns" .. kind
	end
	for _, kind in ipairs({ "Error", "Warn", "Info", "Hint", "Ok" }) do
		gutter[#gutter + 1] = "DiagnosticSign" .. kind
	end
	for _, name in ipairs(gutter) do
		local spec = hl(name)
		if spec.bg then -- group không có nền (hoặc chưa định nghĩa) => giữ nguyên, kể cả link mặc định của plugin
			spec.bg = nil
			g[name] = spec
		end
	end
	-- ...trừ sign diagnostic: chip nền nhạt theo mức (config/diagnostic.lua), dễ thấy khi lướt
	for name, color in pairs(sev) do
		g["DiagnosticSign" .. name] = chip(color, c.bg)
	end

	-- Màu mode (config/autocmds.lua, guicursor ở config/options.lua): số dòng hiện tại + con trỏ cùng màu khối mode của statusline. Theme không có
	-- MiniStatuslineMode* (vd. link mặc định của mini sang Cursor/Diff*) => màu vai trò mode_*.
	local mode_role = {
		Normal = c.mode_normal,
		Insert = c.info,
		Visual = c.mode_visual,
		Replace = c.mode_replace,
		Command = c.mode_command,
		Other = c.hint,
	}
	local visual
	for mode, fallback in pairs(mode_role) do
		local color = hex(hl("MiniStatuslineMode" .. mode).bg) or fallback
		g["CursorLineNr" .. mode] = { fg = color, bold = true }
		g["Cursor" .. mode] = { fg = c.bg, bg = color }
		if mode == "Visual" then
			visual = color
		end
	end
	-- Vùng chọn nhuộm màu mode visual (cùng tông con trỏ/số dòng/khối mode), chữ giữ màu syntax
	g.Visual = { bg = blend(visual, c.bg, 0.22) }
	g.VisualNOS = { bg = blend(visual, c.bg, 0.14) }
	-- Tìm kiếm: mọi kết quả = nền nhạt (chữ giữ màu syntax), kết quả đang đứng = chip đậm.
	-- IncSearch cũng là màu yank/paste (vim.hl.hl_op) => cùng một "đang chọn".
	g.Search = { bg = blend(c.cursearch, c.bg, 0.25) }
	g.CurSearch = { fg = c.bg, bg = c.cursearch, bold = true }
	g.IncSearch = "CurSearch"
	-- Inlay hint (<leader>uh): chip mờ nghiêng, cùng kiểu chip diagnostic => tách khỏi code
	g.LspInlayHint = { fg = c.fg_muted, bg = blend(c.fg_muted, c.bg, 0.12), italic = true }
	-- Fold đóng (config/ui.lua foldtext): dòng đầu giữ màu syntax, không nền; chip số dòng cuối dòng
	g.Folded = { fg = c.fg_muted }
	g.UserFoldCount = { fg = c.fg_muted, bg = blend(c.fg_muted, c.bg, 0.15), italic = true }
	g.CursorLineNr = "CursorLineNrNormal"

	-- Chữ: comment nghiêng, keyword điều khiển đậm => phân cấp bằng kiểu chữ, không thêm màu
	g.Comment = vim.tbl_extend("force", hl("Comment"), { italic = true })
	local keyword = hl("Keyword")
	for _, name in ipairs({ "@keyword.return", "@keyword.conditional", "@keyword.repeat", "@keyword.exception" }) do
		local spec = hl(name)
		g[name] = vim.tbl_extend("force", next(spec) and spec or keyword, { bold = true })
	end
	-- Bớt màu: biến chữ thường, dấu câu mờ => màu chỉ còn cho keyword/function/string/type
	g["@variable"] = { fg = c.fg }
	g["@lsp.type.variable"] = "@variable"
	g["@punctuation.bracket"] = { fg = c.comment }
	g["@punctuation.delimiter"] = { fg = c.fg_muted }
	-- Ngoặc khớp: gạch chân đậm thay vì khối nền
	g.MatchParen = { fg = c.accent, bold = true, underline = true }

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
	g.MiniStarterFooter = { fg = c.fg_faint }
	return g
end

-- Nền split file không focus (namespace riêng, gắn từng cửa sổ ở config/autocmds.lua): pha nhẹ về phía nền
-- popup. Không dùng NormalNC global: nó tô cả float không focus (hover, notify, preview picker).
function M.inactive(c)
	local bg = require("theme").blend(c.bg_menu, c.bg, 0.5)
	return {
		Normal = { fg = c.fg, bg = bg },
		WinBarNC = { fg = c.fg_muted, bg = bg },
	}
end

return M
