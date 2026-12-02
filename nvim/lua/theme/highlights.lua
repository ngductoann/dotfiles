-- Group RIÊNG của config (không có trong Neovim, plugin hay base46): chip diagnostic/notify, số dòng +
-- con trỏ theo mode, winbar, fold. theme.apply() đặt chúng lên trên highlight base46 mỗi lần nạp theme.
-- Group chuẩn của Neovim/plugin (Normal, Pmenu, DiagnosticSign*, BlinkCmp*, Snacks*…) KHÔNG đặt ở đây: của base46.
-- Chỉ dùng tên màu đã giải (`c`: lua/theme/init.lua), không ghi hex. Giá trị: bảng của nvim_set_hl, hoặc chuỗi = link.
local M = {}
local theme = require("theme")
local blend = theme.blend

-- fg / bg (hex) của group base46 đang đặt (đi theo link; reverse => đảo fg/bg như Neovim vẽ)
local function attr(name, key)
	local hl = vim.api.nvim_get_hl(0, { name = name, link = false, create = false })
	if hl.reverse then
		key = key == "fg" and "bg" or "fg"
	end
	return hl[key] and ("#%06x"):format(hl[key]) or nil
end
local function foreground(name) return attr(name, "fg") end
local function background(name) return attr(name, "bg") end

-- Chữ mờ (dim, faint, màu pha về nền) vẫn phải đọc được: mọi group có fg đạt tối thiểu MIN_CONTRAST với nền của nó
-- (group không nền: cả nền editor lẫn nền float), thiếu thì kéo dần về phía chữ/nền tương phản hơn.
-- Bỏ qua nét trang trí cố ý hoà vào nền: cạnh chéo powerline (*Cap), vạch ngăn (*Sep*).
local MIN_CONTRAST = 3
local function decorative(name) return name:find("Cap$") or name:find("Sep") end
local function lift(g, c)
	for name, spec in pairs(g) do
		local fg = type(spec) == "table" and spec.fg
		if type(fg) == "string" and fg:find("^#%x+$") and not decorative(name) then
			local bgs = type(spec.bg) == "string" and spec.bg:find("^#") and { spec.bg } or { c.bg, c.bg_float }
			local toward = theme.contrast(c.fg, bgs[1]) >= theme.contrast(c.bg, bgs[1]) and c.fg or c.bg
			spec.fg = theme.readable(fg, bgs, MIN_CONTRAST, toward)
		end
	end
	return g
end

local function custom(c)
	local g, float_bg = {}, c.bg_float
	-- Chip = tiêu đề kiểu NvChad (SnacksPickerTitle / TelescopePromptTitle của base46): chữ black đậm trên nền màu đặc
	local function chip(color) return { fg = c.black, bg = color, bold = true } end

	local sev = { Error = c.error, Warn = c.warn, Info = c.info, Hint = c.hint }

	-- Float diagnostic (config/diagnostic.lua): chip mức, nguồn mờ, tiêu đề
	for name, color in pairs(sev) do
		g["DiagnosticFloatChip" .. name] = chip(color)
	end
	g.DiagnosticFloatSource = { fg = c.fg_muted }
	g.DiagnosticFloatTitle = "FloatTitle"
	-- Hai đầu khối quanh tiêu đề float (util.title): màu = nền FloatTitle của base46 (chữ white nền grey) trên nền float
	g.FloatTitleCap = { fg = background("FloatTitle") or float_bg, bg = float_bg }

	-- Thông báo snacks.notifier (style "toast" ở plugins/snacks.lua): khối nền float, vạch trái màu mức (viền
	-- NotifyBorder*: chỉ cạnh trái có glyph, còn lại là đệm cùng nền), tiêu đề = chip màu mức. Màu mức như
	-- integration "notify" của base46 (nvim-notify): ERROR red · WARN orange · INFO green · DEBUG grey · TRACE purple
	for name, color in pairs({ Error = c.red, Warn = c.orange, Info = c.green, Debug = c.grey, Trace = c.purple }) do
		g["NotifyBorder" .. name] = { fg = color, bg = float_bg }
		g["NotifyChip" .. name] = chip(color)
		g["NotifyChip" .. name .. "Cap"] = { fg = color, bg = float_bg }
	end

	-- Số dòng hiện tại và con trỏ cùng màu khối mode của statusline (config/autocmds.lua đổi link CursorLineNr theo mode,
	-- 'guicursor' ở config/options.lua). Màu mode = mode_* (lua/theme/init.lua, = St_*Mode của statusline NvChad).
	for mode, color in pairs({
		Normal = c.mode_normal,
		Insert = c.mode_insert,
		Visual = c.mode_visual,
		Replace = c.mode_replace,
		Command = c.mode_command,
		Other = c.mode_other,
	}) do
		g["CursorLineNr" .. mode] = { fg = color, bold = true }
		g["Cursor" .. mode] = { fg = c.bg, bg = color }
	end
	g.CursorLineNr = "CursorLineNrNormal"

	-- Màn hình khởi động nvdash (M.nvdash ở lua/chadrc.lua): logo khối █ gradient blue → purple trên nền bóng mờ,
	-- nút = icon màu + nhãn + phím là chip màu (như tiêu đề picker NvChad), vạch ngăn / dấu · mờ (decorative: *Sep)
	for i = 1, 6 do
		g["NvDashLogo" .. i] = { fg = blend(c.purple, c.blue, (i - 1) / 5), bold = true }
	end
	g.NvDashLogoShadow = { fg = c.one_bg3 }
	g.NvDashSub = { fg = c.fg_muted }
	g.NvDashAccent = { fg = c.blue }
	g.NvDashSep = { fg = c.one_bg3 }
	g.NvDashLabel = { fg = c.fg }
	g.NvDashSection = { fg = c.fg_muted, bold = true }
	-- Phím mở file gần đây: chip dịu (nền one_bg2), không tranh màu với các nút chính
	g.NvDashKeyRecent = { fg = c.fg_emphasis, bg = c.one_bg2, bold = true }
	g.NvDashStat = { fg = c.fg_emphasis, bold = true }
	for name, color in pairs({
		Blue = c.blue,
		Green = c.green,
		Yellow = c.yellow,
		Purple = c.purple,
		Pink = c.pink,
		Orange = c.orange,
		Cyan = c.cyan,
		Teal = c.teal,
		Red = c.red,
	}) do
		g["NvDashIcon" .. name] = { fg = color }
		g["NvDashKey" .. name] = chip(color)
	end

	-- Tên file theo loại trong oil (util.file_kind_hl, plugins/oil.lua), như yazi / dircolors
	g.UserFileImage = { fg = c.yellow }
	g.UserFileMedia = { fg = c.purple }
	g.UserFileArchive = { fg = c.red }
	g.UserFileDoc = { fg = c.cyan }

	-- Fold đóng (config/ui.lua foldtext): chip số dòng cuối dòng
	g.UserFoldCount = { fg = c.fg_muted, bg = blend(c.fg_muted, c.bg, 0.15), italic = true }

	-- render-markdown: checkbox [-] tự thêm (plugins/render-markdown.lua)
	g.RenderMarkdownTodo = { fg = c.warn }

	-- Winbar (config/winbar.lua): split focus = tên file đậm + breadcrumb, split khác = tên file mờ + diagnostic
	g.WinBar = { fg = c.fg_secondary, bg = c.bg }
	g.WinBarNC = { fg = c.fg_muted, bg = c.bg }
	g.WinBarFile = { fg = c.fg_emphasis, bg = c.bg, bold = true }
	g.WinBarModified = { fg = c.changed, bg = c.bg, bold = true }
	-- Breadcrumb navic sau viên tên file (chỉ split focus): icon cùng màu kind với menu blink (chỉ lấy fg: atom_colored
	-- có nền chip, NavicIcons* có nền statusline), tên symbol chữ phụ, symbol trong cùng sáng đậm, › mờ.
	g.WinBarCrumb = { fg = c.fg_secondary, bg = c.bg }
	g.WinBarCrumbSep = { fg = c.fg_faint, bg = c.bg }
	g.WinBarSymbol = { fg = c.fg_emphasis, bg = c.bg, bold = true }
	-- NavicIcons* (integration "navic" của base46) trước: đủ kind của documentSymbol (Package, Namespace, Array,
	-- Object, String, Number, Boolean, Null, Key…) mà BlinkCmpKind* (kind completion) không có; kind chung cùng màu
	for kind in pairs(require("config.util").kind_icons()) do
		local fg = foreground("NavicIcons" .. kind) or foreground("BlinkCmpKind" .. kind)
		g["WinBarKind" .. kind] = { fg = fg or c.fg_secondary, bg = c.bg }
	end
	-- Split không focus: E/W của chính nó ở mép phải winbar (statusline chỉ nói về cửa sổ focus), màu dịu
	for label, color in pairs({ E = c.error, W = c.warn, I = c.info, H = c.hint }) do
		g["WinBarDiag" .. label] = { fg = blend(color, c.bg, 0.7), bg = c.bg }
	end

	return lift(g, c)
end

function M.editor(c) return custom(c) end

-- Nền split file không focus (namespace riêng, gắn từng cửa sổ ở config/autocmds.lua): pha nhẹ về phía nền
-- popup. Không dùng NormalNC global: nó tô cả float không focus (hover, notify, preview picker).
function M.inactive(c)
	return lift({
		Normal = { fg = c.fg, bg = c.bg_inactive },
		WinBarNC = { fg = c.fg_muted, bg = c.bg_inactive },
		WinBarDiagE = { fg = blend(c.error, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagW = { fg = blend(c.warn, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagI = { fg = blend(c.info, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagH = { fg = blend(c.hint, c.bg_inactive, 0.7), bg = c.bg_inactive },
	}, c)
end

return M
