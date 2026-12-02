-- Giao diện kiểu NvChad chung với nvim, tmux, waybar (góc vuông, separator "block"). Màu: plugins/palette.yazi (sinh
-- theo theme base46 bởi scripts/themes.lua), tên = tên base_30 của base46.
--   Header = tabufline:   1 <dir> dotfiles [ 2 <dir> ~ ]  ~/đường/dẫn (filter: x)              [<sel> 3][<host> host]
--     nền TbFill (black2), tab hiện tại = TbBufOn (nền terminal, chữ white đậm), tab khác = TbBufOff (light_grey);
--     số mục chọn / cắt / chép = khối màu như nút tabufline, host = TbThemeToggleBtn (one_bg3)
--   Status = statusline "default":  [<vim> NORMAL ]▌[<icon> init.lua ] <size> 4.2K <clock> 01.12 14:32
--                                                          drwxr-xr-x [<dir>][ dotfiles ][<pos>][ 12/40 ]
--     khối mode = St_*Mode (thường nord_blue · chọn St_VisualMode · bỏ chọn St_ReplaceMode) + khe grey (St_EmptySpace),
--     file đang trỏ = ô St_file (lightbg), size / mtime = St_gitIcons, ô cwd = St_cwd_* (red), ô vị trí = St_pos_* (green)
--     nền thanh = statusline_bg ([status] overall ở theme.toml)
local c = require("palette")

-- Span màu; fg/bg nil = giữ màu bên dưới, "reset" = màu mặc định của terminal
local function span(s, fg, bg)
	local sp = ui.Span(s)
	if fg then
		sp = sp:fg(fg)
	end
	return bg and sp:bg(bg) or sp
end

-- Ô [icon nền màu][chữ nền lightbg] cuối statusline NvChad (St_cwd_*, St_pos_*)
local function cell(icon, icon_fg, icon_bg, text, text_fg)
	return ui.Line({ span(" " .. icon .. " ", icon_fg, icon_bg), span(" " .. text .. " ", text_fg, c.lightbg) })
end

-- ── Danh sách file: icon mặc định của yazi (Nerd Font), cột size mờ cho đỡ rối ─
local size = Linemode.size
function Linemode:size() return span(size(self), c.light_grey) end

-- ── Mode (dùng chung cho header / status) ───────────────────────────────────────
local function mode(tab)
	local m = tab.mode
	if m.is_select then
		return c.mode_visual, "SELECT"
	elseif m.is_unset then
		return c.mode_replace, "UNSET"
	end
	return c.mode_normal, "NORMAL"
end

-- ── Header = tabufline ──────────────────────────────────────────────────────────
-- Tab: hiện tại nền terminal chữ white đậm, tab khác chữ light_grey trên nền black2 (cùng bề rộng => không nhảy chữ)
function Header:tabs()
	local spans = {}
	for i = 1, #cx.tabs do
		local t = cx.tabs[i]
		local name = ui.truncate(t.name ~= "" and t.name or (t.current.cwd.name or "/"), { max = 20 })
		local text = string.format("  %d \u{f024b} %s  ", i, name)
		if i == cx.tabs.idx then
			spans[#spans + 1] = span(text, c.white, "reset"):bold()
		else
			spans[#spans + 1] = span(text, c.light_grey)
		end
	end
	return ui.Line(spans)
end

-- ~/đường/ + dẫn: thư mục cha light_grey, tên thư mục white đậm, cờ search/filter/find light_grey
function Header:cwd(left)
	local max = self._area.w - self._right_width - left - 2
	if max <= 0 then
		return ""
	end
	local full = ya.readable_path(tostring(self._current.cwd))
	local parent, name = full:match("^(.*/)([^/]+)$")
	if not parent then
		parent, name = "", full
	end
	local flags = self:flags()
	if ui.width(name .. flags) + 1 > max then
		return span(" " .. ui.truncate(name .. flags, { max = max - 1, rtl = true }), c.white):bold()
	end
	parent = ui.truncate(parent, { max = max - 1 - ui.width(name .. flags), rtl = true })
	return ui.Line({ span(" " .. parent, c.light_grey), span(name, c.white):bold(), span(flags, c.light_grey) })
end

function Header:left()
	local tabs = self:tabs()
	return ui.Line({ tabs, self:cwd(tabs:width()) })
end

-- Chọn / cắt / chép = khối màu (chữ black) như nút tabufline · host = TbThemeToggleBtn
function Header:count()
	local selected = #self._tab.selected
	if selected > 0 then
		return span(" \u{f0486} " .. selected .. " ", c.black, c.yellow):bold()
	elseif #cx.yanked > 0 then
		local cut = cx.yanked.is_cut
		return span((cut and " \u{f0190} " or " \u{f018f} ") .. #cx.yanked .. " ", c.black, cut and c.red or c.green):bold()
	end
	return ""
end

function Header:right()
	local host = ya.host_name and ya.host_name()
	return ui.Line({ self:count(), host and span(" \u{f0379} " .. host .. " ", c.white, c.one_bg3):bold() or "" })
end

-- Nền TbFill cho cả dòng (yazi không có style "overall" cho header)
function Header:redraw()
	local right = self:children_redraw(self.RIGHT)
	self._right_width = right:width()
	local left = self:children_redraw(self.LEFT)
	return {
		ui.Text(""):area(self._area):style(ui.Style():bg(c.black2)),
		ui.Line(left):area(self._area),
		ui.Line(right):area(self._area):align(ui.Align.RIGHT),
	}
end

Header._left = { { "left", id = 1, order = 1000 } }
Header._right = { { "right", id = 1, order = 1000 } }

-- Tab đã nằm trong header => tắt dòng tab riêng
function Tabs.height() return 0 end

-- ── Status = statusline NvChad ──────────────────────────────────────────────────
-- [<vim> NORMAL ]▌[ icon tên-file ]: khối mode + khe grey + ô St_file
function Status:head()
	local color, name = mode(self._tab)
	local spans = { span(" \u{e7c5} " .. name .. " ", c.black, color):bold(), span(" ", nil, c.grey) }
	local h = self._current.hovered
	if h then
		local icon = th.icon:match(h)
		local label = (icon and icon.text .. " " or "") .. ui.printable(h.name)
		spans[#spans + 1] = span(" " .. ui.truncate(label, { max = 40 }) .. " ", c.white, c.lightbg)
	end
	return ui.Line(spans)
end

-- size / mtime = St_gitIcons (stl_info đậm) trên nền thanh
function Status:info()
	local h = self._current.hovered
	if not h then
		return ""
	end
	local parts = { "  \u{f02ca} " .. ya.readable_size(h:size() or h.cha.len or 0) }
	local t = math.floor(h.cha.mtime or 0)
	if t > 0 then
		parts[#parts + 1] = "  \u{f0954} " .. os.date(os.date("%Y", t) == os.date("%Y") and "%d.%m %H:%M" or "%d.%m.%Y", t)
	end
	return span(table.concat(parts), c.stl_info):bold()
end

function Status:left() return ui.Line({ self:head(), self:info() }) end

-- drwxr-xr-x (= [status] perm_* ở theme.toml) · ô cwd (St_cwd: icon one_bg trên red, tên thư mục white trên lightbg) ·
-- ô vị trí (St_pos: icon black trên green, "12/40" green trên lightbg)
function Status:right()
	local n = #self._current.files
	local pos = string.format("%d/%d", math.min(self._current.cursor + 1, n), n)
	local spans = { self:perm(), span("  ") }
	if self._area.w > 85 then -- như NvChad: cửa sổ hẹp thì ẩn ô cwd
		spans[#spans + 1] = cell("\u{f024b}", c.one_bg, c.red, self._current.cwd.name or "/", c.white)
	end
	spans[#spans + 1] = cell("\u{e612}", c.black, c.green, pos, c.green)
	return ui.Line(spans)
end

Status._left = { { "left", id = 1, order = 1000 } }
Status._right = { { "right", id = 2, order = 1000 } }
