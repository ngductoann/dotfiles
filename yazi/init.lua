-- Giao diện "simple retro" chung với polybar/tmux: khối chính (tab hiện tại) = nền accent · thông tin = NHÃN mờ +
-- giá trị · ngăn bằng │ mờ · không icon. Màu: plugins/palette.yazi (sinh theo theme bởi scripts/themes.lua).
--   Header (= status bar tmux):  NOR  1 dotfiles  2 ~   ~/đường/dẫn (filter: x)           SEL 3 │ host
--   Status:                      SIZE 4.2K │ MOD 01.12 14:32                        drwxr-xr-x │ 12/40
--   khối mode = khối session của tmux: thường = nền bg_raised · chọn = mode_visual · unset = mode_replace
local c = require("palette")

local function span(s, fg) return ui.Span(s):fg(fg) end

-- NHÃN giá-trị (nhãn mờ, giá trị màu fg hoặc màu truyền vào)
local function item(label, value, color) return ui.Line({ span(label .. " ", color or c.fg_faint), span(value, color or c.fg) }) end

-- Khối đặc: nền color, chữ fg (mặc định chữ nền tối)
local function solid(color, text, fg) return ui.Line({ ui.Span(" " .. text .. " "):fg(fg or c.bg):bg(color):bold() }) end

-- Ghép các phần, bỏ phần rỗng, ngăn bằng sep() (mặc định " "; hàm để mỗi chỗ ngăn là một Span mới)
local function join(parts, sep)
	local out = {}
	for _, p in ipairs(parts) do
		if p and p ~= "" then
			if #out > 0 then
				out[#out + 1] = sep and sep() or " "
			end
			out[#out + 1] = p
		end
	end
	return ui.Line(out)
end

local function bar() return span(" │ ", c.fg_faint) end

-- ── Danh sách file: icon mặc định của yazi (Nerd Font), cột size mờ cho đỡ rối ─
local size = Linemode.size
function Linemode:size() return span(size(self), c.fg_muted) end

-- ── Header = status bar tmux ─────────────────────────────────────────────────
function Header:mode()
	local m = self._tab.mode
	if m.is_select then
		return solid(c.mode_visual, "VIS")
	elseif m.is_unset then
		return solid(c.mode_replace, "UNS")
	end
	return solid(c.bg_raised, "NOR", c.fg)
end

-- Tab như tab tmux: hiện tại = khối accent, còn lại = chữ mờ
function Header:tabs()
	local spans = {}
	for i = 1, #cx.tabs do
		local t = cx.tabs[i]
		local name = ui.truncate(t.name ~= "" and t.name or (t.current.cwd.name or "/"), { max = 20 })
		local text = string.format(" %d %s ", i, name)
		if i == cx.tabs.idx then
			spans[#spans + 1] = ui.Span(text):fg(c.bg):bg(c.accent):bold()
		else
			spans[#spans + 1] = ui.Span(text):fg(c.fg_muted)
		end
	end
	return ui.Line(spans)
end

-- ~/đường/dẫn (= tiêu đề cửa sổ của polybar) + cờ search/filter/find
function Header:cwd()
	local left = join({ self:mode(), self:tabs() }):width() + 3
	local max = self._area.w - self._right_width - left
	if max <= 0 then
		return ""
	end
	local path = ui.truncate(ya.readable_path(tostring(self._current.cwd)) .. self:flags(), { max = max, rtl = true })
	return span(path, c.fg_muted)
end

function Header:left() return join({ self:mode(), self:tabs(), self:cwd() }) end

-- SEL 3 (chọn) / CUT 2 / YANK 2 · host (= host của tmux)
function Header:count()
	local selected = #self._tab.selected
	if selected > 0 then
		return item("SEL", tostring(selected), c.yellow)
	elseif #cx.yanked > 0 then
		return cx.yanked.is_cut and item("CUT", tostring(#cx.yanked), c.red) or item("YANK", tostring(#cx.yanked), c.green)
	end
	return ""
end

function Header:host()
	local host = ya.host_name and ya.host_name()
	return host and span(host, c.fg_muted) or ""
end

function Header:right() return ui.Line({ join({ self:count(), self:host() }, bar), " " }) end

Header._left = { { "left", id = 1, order = 1000 } }
Header._right = { { "right", id = 1, order = 1000 } }

-- Tab đã nằm trong header => tắt dòng tab riêng
function Tabs.height() return 0 end

-- ── Status = module polybar ──────────────────────────────────────────────────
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
	return item("MOD", os.date(os.date("%Y", t) == os.date("%Y") and "%d.%m %H:%M" or "%d.%m.%Y", t))
end

-- drwxr-xr-x: từng quyền tô màu theo theme.toml [status] perm_*
local perm = Status.perm
function Status:perm() return perm(self) end

-- 12/40: số dòng hiện tại đậm accent
function Status:position()
	local n = #self._current.files
	return ui.Line({
		ui.Span(tostring(math.min(self._current.cursor + 1, n))):fg(c.accent):bold(),
		span("/" .. n, c.fg_muted),
	})
end

function Status:left() return ui.Line({ " ", join({ self:size(), self:mtime() }, bar) }) end
function Status:right() return ui.Line({ join({ self:perm(), self:position() }, bar), " " }) end

Status._left = { { "left", id = 1, order = 1000 } }
Status._right = { { "right", id = 2, order = 1000 } }
