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
	g.DiagnosticFloatTitle = { fg = c.accent, bg = float_bg, bold = true }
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
	return g
end

return M
