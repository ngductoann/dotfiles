-- Giao diện "viên thuốc" bo tròn chung với statusline/winbar nvim, tmux, waybar: viên đặc cho mode / host / vị trí,
-- viên nhạt (soft) cho tab hiện tại, phần còn lại nằm thẳng trên nền terminal, cách nhau bằng khoảng trắng. Màu:
-- plugins/palette.yazi (sinh theo theme bởi scripts/themes.lua): icon/nhãn bar_icon + giá trị bar_label như statusline nvim.
--   Header (= status bar tmux):  (NORMAL)  1 dotfiles  (2 ~)  ~/đường/dẫn (filter: x)          SELECT 3  (host)
--   Status (= statusline nvim):  SIZE 4.2K   MODIFIED 01.12 14:32                         drwxr-xr-x  (12/40)
--   viên mode = viên session tmux: thường = mode_normal · chọn = mode_visual · bỏ chọn = mode_replace (chữ tối)
--   viên host / vị trí = cùng màu mode (= viên vị trí statusline nvim) · tab hiện tại = viên nhạt (= tab tmux)
local c = require("palette")

-- = util.ROUND của nvim: hai đầu vuông (khối đặc █) của viên (left: viên nằm bên phải glyph, right: bên trái)
local RD = { left = "\u{2588}", right = "\u{2588}" }

-- Span màu; bg nil = nền terminal
local function span(s, fg, bg)
	local sp = ui.Span(s)
	if fg then
		sp = sp:fg(fg)
	end
	return bg and sp:bg(bg) or sp
end
-- Viên thuốc: hai đầu tròn màu `bg` trên nền terminal + chữ `fg` nền `bg` (đậm)
local function pill(text, fg, bg) return ui.Line({ span(RD.left, bg), span(text, fg, bg):bold(), span(RD.right, bg) }) end

-- NHÃN giá-trị trên nền bg: trong chip = nhãn bar_icon + giá trị bar_label (như statusline nvim); `color` = cả hai một màu
local function item(label, value, bg, color)
	return ui.Line({ span(label .. " ", color or c.bar_icon, bg), span(value, color or c.bar_label, bg) })
end

-- Ghép các phần, bỏ phần rỗng, ngăn bằng sep() (hàm để mỗi chỗ ngăn là một Span mới)
local function join(parts, sep)
	local out = {}
	for _, p in ipairs(parts) do
		if p and p ~= "" then
			if #out > 0 then
				out[#out + 1] = sep()
			end
			out[#out + 1] = p
		end
	end
	return out
end

local function gap() return span("   ") end

-- ── Danh sách file: icon mặc định của yazi (Nerd Font), cột size mờ cho đỡ rối ─
local size = Linemode.size
function Linemode:size() return span(size(self), c.fg_muted) end

-- ── Header = status bar tmux ─────────────────────────────────────────────────
function Header:mode_color()
	local m = self._tab.mode
	if m.is_select then
		return c.mode_visual, "SELECT"
	elseif m.is_unset then
		return c.mode_replace, "UNSET"
	end
	return c.mode_normal, "NORMAL"
end

-- (NORMAL)  1 dotfiles  (2 ~)  3 src: tab hiện tại = viên nhạt, tab khác chữ mờ (1 khoảng trắng mỗi bên = chỗ hai đầu
-- tròn => đổi tab không làm chữ nhảy)
function Header:mode_tabs()
	local color, name = self:mode_color()
	local spans = { pill(name, c.bg, color), span(" ") }
	for i = 1, #cx.tabs do
		local t = cx.tabs[i]
		local tname = ui.truncate(t.name ~= "" and t.name or (t.current.cwd.name or "/"), { max = 20 })
		local text = string.format("%d %s", i, tname)
		spans[#spans + 1] = span(" ")
		if i == cx.tabs.idx then
			spans[#spans + 1] = pill(text, c.soft_fg, c.soft)
		else
			spans[#spans + 1] = span(" " .. text .. " ", c.fg_muted)
		end
	end
	return ui.Line(spans)
end

-- ~/đường/ + dẫn (= đường dẫn của statusline nvim: thư mục cha dịu, tên thư mục bar_title đậm) + cờ search/filter/find
function Header:cwd(left)
	local max = self._area.w - self._right_width - left - 1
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
		return span(" " .. ui.truncate(name .. flags, { max = max - 1, rtl = true }), c.bar_title):bold()
	end
	parent = ui.truncate(parent, { max = max - 1 - ui.width(name .. flags), rtl = true })
	return ui.Line({ span(" " .. parent, c.gray), span(name, c.bar_title):bold(), span(flags, c.gray) })
end

function Header:left()
	local head = self:mode_tabs()
	return ui.Line({ head, self:cwd(head:width()) })
end

-- SELECT 3 (chọn) / CUT 2 / YANK 2 (chữ màu trên nền terminal) · host = viên màu mode (= host của tmux)
function Header:count()
	local selected = #self._tab.selected
	if selected > 0 then
		return item("SELECT", tostring(selected), nil, c.yellow)
	elseif #cx.yanked > 0 then
		return cx.yanked.is_cut and item("CUT", tostring(#cx.yanked), nil, c.red) or item("YANK", tostring(#cx.yanked), nil, c.green)
	end
	return ""
end

function Header:right()
	local host = ya.host_name and ya.host_name()
	local count = self:count()
	local spans = { count, count ~= "" and "  " or "" }
	if host then
		spans[#spans + 1] = pill(host, c.bg, (self:mode_color()))
	end
	return ui.Line(spans)
end

Header._left = { { "left", id = 1, order = 1000 } }
Header._right = { { "right", id = 1, order = 1000 } }

-- Tab đã nằm trong header => tắt dòng tab riêng
function Tabs.height() return 0 end

-- ── Status = statusline nvim ──────────────────────────────────────────────────
function Status:size()
	local h = self._current.hovered
	if not h then
		return ""
	end
	return item("SIZE", ya.readable_size(h:size() or h.cha.len or 0))
end

function Status:mtime()
	local h = self._current.hovered
	local t = h and math.floor(h.cha.mtime or 0) or 0
	if t == 0 then
		return ""
	end
	return item("MODIFIED", os.date(os.date("%Y", t) == os.date("%Y") and "%d.%m %H:%M" or "%d.%m.%Y", t))
end

-- drwxr-xr-x trên nền terminal: loại xanh dương, r vàng, w đỏ, x xanh lá, - mờ (= theme.toml [status] perm_*)
local PERM = { r = c.yellow, w = c.red, x = c.green, s = c.green, t = c.green, ["-"] = c.fg_faint }
function Status:perm()
	local h = self._current.hovered
	local perm = h and h.cha:perm()
	if not perm then
		return ""
	end
	local spans = {}
	for i = 1, #perm do
		local ch = perm:sub(i, i)
		spans[i] = span(ch, i == 1 and (ch == "-" and c.fg_faint or c.blue) or PERM[ch] or c.fg)
	end
	return ui.Line(spans)
end

function Status:left()
	local parts = join({ self:size(), self:mtime() }, gap)
	if #parts == 0 then
		return ""
	end
	table.insert(parts, 1, span(" "))
	return ui.Line(parts)
end

-- drwxr-xr-x (12/40): số dòng hiện tại đậm trên viên màu mode (= viên vị trí statusline nvim)
function Status:right()
	local mode = Header.mode_color(self) -- Status cũng có self._tab
	local n = #self._current.files
	local perm = self:perm()
	local spans = {}
	if perm ~= "" then
		spans = { perm, span("  ") }
	end
	spans[#spans + 1] = span(RD.left, mode)
	spans[#spans + 1] = span(tostring(math.min(self._current.cursor + 1, n)), c.bg, mode):bold()
	spans[#spans + 1] = span("/" .. n, c.bg, mode)
	spans[#spans + 1] = span(RD.right, mode)
	return ui.Line(spans)
end

Status._left = { { "left", id = 1, order = 1000 } }
Status._right = { { "right", id = 2, order = 1000 } }
