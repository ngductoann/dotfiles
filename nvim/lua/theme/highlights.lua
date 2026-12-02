-- Highlight của theme: M.editor(c, base) = base (highlight gốc của theme, lua/theme/groups/<họ>.lua: giao diện,
-- cú pháp, diagnostic, diff, plugin) + custom(c): CHỈ group riêng của config (statusline, winbar, dashboard…).
-- Group chuẩn của Neovim/plugin không đặt lại ở đây => giống hệt theme gốc.
-- Chỉ dùng tên màu đã giải (`c`: palette + vai trò ở lua/theme/init.lua), không ghi hex. Giá trị: bảng của
-- nvim_set_hl, hoặc chuỗi = link.
local M = {}
local theme = require("theme")
local blend = theme.blend

-- fg / bg của group trong bảng `g` (đi theo link, kể cả { link = … }); reverse => đảo fg/bg như Neovim vẽ
local function attr(g, name, key)
	local spec = g[name]
	for _ = 1, 20 do
		if type(spec) == "string" then
			spec = g[spec]
		elseif type(spec) == "table" and spec.link then
			spec = g[spec.link]
		else
			break
		end
	end
	if type(spec) ~= "table" then
		return nil
	end
	if spec.reverse then
		key = key == "fg" and "bg" or "fg"
	end
	local v = spec[key]
	return type(v) == "string" and v:find("^#%x%x%x%x%x%x$") and v or nil
end
local function foreground(g, name) return attr(g, name, "fg") end
local function background(g, name) return attr(g, name, "bg") end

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

-- Group RIÊNG của config (không có trong Neovim hay plugin: thành phần tự viết như statusline, winbar,
-- dashboard, chip blink/diagnostic, tag TODO mở rộng…). Group chuẩn của Neovim/plugin (Normal, Pmenu, Search,
-- DiagnosticSign*, SnacksPicker*, BlinkCmpKind*…) KHÔNG đặt ở đây: giữ nguyên của theme gốc.
-- Chỉ group ở đây được nâng tương phản (lift).
local function custom(c, base)
	-- Nền float = NormalFloat của theme gốc (bg_float trong palette). Màu nhấn = bar_accent: accent, trừ khi accent cùng
	-- tông đỏ với error => trông như báo lỗi.
	local g, float_bg = {}, c.bg_float
	local function chip(color, bg) return { fg = blend(color, c.fg, 0.95), bg = theme.tint(color, bg, 0.2), bold = true } end

	-- Statusline tự viết (plugins/mini-statusline.lua), kiểu "khối nổi" bo tròn: nền thanh = nền editor (StatusLine);
	-- mỗi phần là một viên bg_raised riêng (StlBlock: icon bar_icon + chữ bar_label, đường dẫn dịu StlPath, tên file
	-- bar_title đậm StlFile); mode / vị trí = viên đặc màu mode (MiniStatuslineMode* của theme gốc) dính liền viên
	-- git / phần trăm. Đầu tròn + chỗ nối: group PlSep_* tạo động ở config/util.lua.
	local stl_bg, blk = c.bg, c.bg_raised
	g.StatusLine = { fg = c.fg, bg = stl_bg }
	g.StatusLineNC = { fg = c.fg_muted, bg = stl_bg }
	g.MiniStatuslineFilename = "StatusLine"
	g.MiniStatuslineDevInfo = "StatusLine"
	g.MiniStatuslineFileInfo = "StatusLine"
	g.MiniStatuslineInactive = "StatusLineNC"
	g.StlBlock = { fg = c.bar_label, bg = blk }
	g.StlLabel = { fg = c.bar_icon, bg = blk }
	g.StlValue = { fg = c.bar_label, bg = blk }
	g.StlAdd = { fg = c.added, bg = blk }
	g.StlChange = { fg = c.changed, bg = blk }
	g.StlDelete = { fg = c.removed, bg = blk }
	for label, color in pairs({ E = c.error, W = c.warn, I = c.info, H = c.hint }) do
		g["StlDiag" .. label] = { fg = color, bg = blk }
	end
	g.StlNameLabel = { fg = c.gray, bg = blk }
	g.StlNameValue = { fg = c.bar_title, bg = blk, bold = true }
	g.StlPath = { fg = c.gray, bg = blk }
	g.StlFile = { fg = c.bar_title, bg = blk, bold = true }
	g.StlModified = { fg = c.changed, bg = blk, bold = true }
	-- REC = viên đỏ như SYNC của tmux
	g.StlRec = { fg = c.bg, bg = c.error, bold = true }

	local sev = { Error = c.error, Warn = c.warn, Info = c.info, Hint = c.hint }

	-- Float diagnostic (config/diagnostic.lua): chip mức, nguồn mờ, tiêu đề
	for name, color in pairs(sev) do
		g["DiagnosticFloatChip" .. name] = chip(color, float_bg)
	end
	g.DiagnosticFloatSource = { fg = c.fg_muted }
	g.DiagnosticFloatTitle = "FloatTitle"
	-- Hai đầu tròn quanh tiêu đề float (util.title: viên thuốc): màu = nền FloatTitle của theme gốc trên nền float
	-- (FloatTitle không có nền riêng => đầu tròn hoà vào nền float)
	g.FloatTitleCap = { fg = background(base, "FloatTitle") or float_bg, bg = float_bg }

	-- Thông báo snacks.notifier (style "toast" ở plugins/snacks.lua): khối nền float, vạch trái màu mức (viền
	-- NotifyBorder*: chỉ cạnh trái có glyph, còn lại là đệm cùng nền), tiêu đề = chip màu mức như chip diagnostic
	for name, color in pairs({ Error = c.error, Warn = c.warn, Info = c.info, Debug = c.hint, Trace = c.gray }) do
		g["NotifyBorder" .. name] = { fg = color, bg = float_bg }
		g["NotifyChip" .. name] = chip(color, float_bg)
		g["NotifyChip" .. name .. "Cap"] = { fg = theme.tint(color, float_bg, 0.2), bg = float_bg }
	end

	-- Icon kind đầu dòng menu blink (plugins/blink.lua) kiểu VSCode: icon trơn trên nền menu, 3 nhóm màu như
	-- symbolIcon.* mặc định của VSCode (dùng màu cùng tên của palette): hàm/method/constructor = tím, biến/field/
	-- interface/enum member = xanh, class/enum/struct/event = cam, còn lại = màu chữ.
	-- Tên kind cột phải (BlinkCmpKindName) = màu chữ phụ của menu gốc (PmenuKind / BlinkCmpLabelDescription), nghiêng.
	local vscode_kind = {
		Method = c.purple,
		Function = c.purple,
		Constructor = c.purple,
		Field = c.blue,
		Variable = c.blue,
		Interface = c.blue,
		EnumMember = c.blue,
		Class = c.orange,
		Enum = c.orange,
		Value = c.orange,
		Struct = c.orange,
		Event = c.orange,
	}
	for kind in pairs(require("config.util").KIND_ICONS) do
		g["BlinkCmpIcon" .. kind] = { fg = vscode_kind[kind] or c.fg }
	end
	g.BlinkCmpIconUnknown = { fg = c.fg }
	g.BlinkCmpKindName = {
		fg = foreground(base, "PmenuKind") or foreground(base, "BlinkCmpLabelDescription") or c.fg_muted,
		italic = true,
	}

	-- Số dòng hiện tại và con trỏ cùng màu khối mode của statusline (config/autocmds.lua đổi link CursorLineNr theo mode,
	-- 'guicursor' ở config/options.lua). Màu mode = mode_* của palette (= MiniStatuslineMode* của theme gốc).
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

	-- Fold đóng (config/ui.lua foldtext): chip số dòng cuối dòng
	g.UserFoldCount = { fg = c.fg_muted, bg = blend(c.fg_muted, c.bg, 0.15), italic = true }

	-- render-markdown: checkbox [-] tự thêm (plugins/render-markdown.lua)
	g.RenderMarkdownTodo = { fg = c.warn }

	-- Winbar tự viết (config/winbar.lua), viên thuốc như statusline: focus = viên nhạt bar_soft chữ bar_soft_fg
	-- (= tab hiện tại của tmux, workspace waybar); split khác = viên bg_raised chữ mờ (WinBarNCChip). "●" = đã sửa.
	g.WinBar = { fg = c.fg_secondary, bg = c.bg }
	g.WinBarNC = { fg = c.fg_faint, bg = c.bg }
	g.WinBarFile = { fg = c.bar_soft_fg, bg = c.bar_soft, bold = true }
	g.WinBarFileCap = { fg = c.bar_soft, bg = c.bg }
	g.WinBarFileModified = { fg = c.changed, bg = c.bar_soft, bold = true }
	g.WinBarNCChip = { fg = c.fg_muted, bg = c.bg_raised }
	g.WinBarNCCap = { fg = c.bg_raised, bg = c.bg }
	g.WinBarModified = { fg = c.changed, bg = c.bg_raised }
	-- Breadcrumb navic sau viên tên file (chỉ split focus): icon cùng màu kind kiểu VSCode như blink (vscode_kind ở
	-- trên), tên symbol chữ phụ, symbol trong cùng sáng đậm, › mờ.
	g.WinBarCrumb = { fg = c.fg_secondary, bg = c.bg }
	g.WinBarCrumbSep = { fg = c.fg_faint, bg = c.bg }
	g.WinBarSymbol = { fg = c.fg_emphasis, bg = c.bg, bold = true }
	for kind in pairs(require("config.util").KIND_ICONS) do
		g["WinBarKind" .. kind] = { fg = vscode_kind[kind] or c.fg_secondary, bg = c.bg }
	end
	-- Split không focus: E/W của chính nó ở mép phải winbar (statusline chỉ nói về cửa sổ focus), màu dịu
	for label, color in pairs({ E = c.error, W = c.warn, I = c.info, H = c.hint }) do
		g["WinBarDiag" .. label] = { fg = blend(color, c.bg, 0.7), bg = c.bg }
	end

	-- Dashboard (config/dashboard.lua), phần tự thêm, màu theo group chuẩn của snacks.dashboard trong theme gốc (theme
	-- không có thì theo link mặc định của snacks: Header → Title, Icon → Special, Footer → Title):
	-- logo gradient SnacksDashboardHeader → SnacksDashboardIcon từ trên xuống, tên project = chữ đậm, dòng thông tin
	-- NHÃN mờ (SnacksDashboardFooter nếu theme có, cũng là nhãn section ACTIONS/RECENT) │ giá trị (chữ thường).
	local function dash(name, fallback) return foreground(base, "SnacksDashboard" .. name) or foreground(base, fallback) end
	local art_top = dash("Header", "Title") or c.accent
	local art_bottom = dash("Icon", "Special") or c.hint
	if art_bottom == art_top then -- vd nightfox: Title = Special => gradient phẳng
		art_bottom = art_top == c.hint and c.accent or c.hint
	end
	for i = 1, 6 do
		g["SnacksDashboardArt" .. i] = { fg = blend(art_top, art_bottom, 1 - (i - 1) / 5) }
	end
	g.SnacksDashboardProject = { fg = c.fg_emphasis, bold = true }
	g.SnacksDashboardLabel = { fg = foreground(base, "SnacksDashboardFooter") or c.fg_muted }
	g.SnacksDashboardValue = { fg = c.fg }
	g.SnacksDashboardSep = { fg = c.fg_faint }

	-- Explorer (sidebar snacks, winhighlight gắn ở config/pick.lua): mặc định snacks dùng NormalFloat như mọi picker,
	-- transparent vẫn giữ nền float => explorer thành khối đặc. Transparent: nền NONE như editor (lộ nền terminal).
	if theme.config.transparent then
		g.SnacksExplorer = { fg = foreground(base, "NormalFloat") or c.fg, bg = "NONE" }
		g.SnacksExplorerBorder = { fg = foreground(base, "FloatBorder") or c.fg_faint, bg = "NONE" }
		g.SnacksExplorerTitle = { fg = foreground(base, "FloatTitle") or c.accent, bg = "NONE", bold = true }
	else
		g.SnacksExplorer = "NormalFloat"
		g.SnacksExplorerBorder = "FloatBorder"
		g.SnacksExplorerTitle = "FloatTitle"
	end
	return lift(g, c)
end

function M.editor(c, base)
	local g = vim.deepcopy(base)
	for name, spec in pairs(custom(c, g)) do
		g[name] = spec
	end
	return g
end

-- Nền split file không focus (namespace riêng, gắn từng cửa sổ ở config/autocmds.lua): pha nhẹ về phía nền
-- popup. Không dùng NormalNC global: nó tô cả float không focus (hover, notify, preview picker).
function M.inactive(c)
	return lift({
		Normal = { fg = c.fg, bg = c.bg_inactive },
		WinBarNC = { fg = c.fg_faint, bg = c.bg_inactive },
		WinBarNCCap = { fg = c.bg_raised, bg = c.bg_inactive },
		WinBarDiagE = { fg = blend(c.error, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagW = { fg = blend(c.warn, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagI = { fg = blend(c.info, c.bg_inactive, 0.7), bg = c.bg_inactive },
		WinBarDiagH = { fg = blend(c.hint, c.bg_inactive, 0.7), bg = c.bg_inactive },
	}, c)
end

return M
