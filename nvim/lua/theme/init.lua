-- Màu dùng chung cho nvim và rice, nguồn duy nhất = theme base46 (NvChad/base46) đang chọn (state ngoài repo: lua/theme/state.lua).
--
--   base46 (plugins/nvchad.lua)   highlight của nvim: theme + integration (compile ra stdpath("data")/base46/)
--   lua/theme/init.lua            base_30/base_16 của theme base46 => "Tên chung" (bg, fg, ansi0–15, mode_*…) + mọi
--                                 tên base_30 (black2, lightbg, statusline_bg…) cho group riêng của config và rice
--   lua/theme/highlights.lua      group RIÊNG của config (chip diagnostic/notify, icon blink, số dòng theo mode…),
--                                 đặt sau base46 mỗi lần nạp theme (User NvThemeReload)
--
-- Đổi theme: <leader>th (theme picker của NvChad, đổi luôn cả rice), hoặc `scripts/theme.sh <tên>`.
-- Thêm theme riêng: lua/themes/<tên>.lua theo đúng định dạng base46 (base_30, base_16, type, polish_hl).
local M = {}

-- Namespace nền split file không focus (gắn từng cửa sổ ở config/autocmds.lua, màu ở highlights.lua M.inactive)
M.inactive_ns = vim.api.nvim_create_namespace("user_inactive")

local function is_hex(v) return type(v) == "string" and v:find("^#%x%x%x%x%x%x$") ~= nil end
-- Kênh sRGB (0–1) => tuyến tính
local function srgb_to_lin(x) return x <= 0.04045 and x / 12.92 or ((x + 0.055) / 1.055) ^ 2.4 end

-- Pha màu: a*t + b*(1-t) (hex "#rrggbb")
function M.blend(a, b, t)
	local function ch(c, i) return tonumber(c:sub(i, i + 1), 16) end
	local out = "#"
	for _, i in ipairs({ 2, 4, 6 }) do
		out = out .. ("%02x"):format(math.floor(ch(a, i) * t + ch(b, i) * (1 - t) + 0.5))
	end
	return out
end

-- Độ tương phản WCAG giữa hai màu hex (1–21)
function M.contrast(a, b)
	local function lum(hex)
		local function ch(i) return srgb_to_lin(tonumber(hex:sub(i, i + 1), 16) / 255) end
		return 0.2126 * ch(2) + 0.7152 * ch(4) + 0.0722 * ch(6)
	end
	local la, lb = lum(a), lum(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- Kéo `fg` về phía `toward` vừa đủ để đạt tương phản `ratio` với mọi nền trong `bgs` (giữ tông màu, dịu nhất có thể)
function M.readable(fg, bgs, ratio, toward)
	local function ok(color)
		for _, bg in ipairs(bgs) do
			if M.contrast(color, bg) < ratio then
				return false
			end
		end
		return true
	end
	if ok(fg) then
		return fg
	end
	local lo, hi = 0, 1
	for _ = 1, 12 do
		local mid = (lo + hi) / 2
		if ok(M.blend(toward, fg, mid)) then
			hi = mid
		else
			lo = mid
		end
	end
	return M.blend(toward, fg, hi)
end

-- Vai trò tự tính (không có sẵn trong base46). Màu UI của rice dùng thẳng tên base_30 ở generic() bên dưới, đúng
-- chỗ NvChad dùng màu đó (comment trong template của scripts/themes.lua ghi tên group NvChad tương ứng).
M.roles = {
	-- Nền split file không focus (highlights.lua M.inactive): pha nhẹ chữ vào nền
	bg_inactive = function(c) return M.blend(c.fg, c.bg, 0.03) end,
	-- Chữ thông tin trên thanh trạng thái = St_gitIcons của statusline NvChad (light_grey sáng thêm 8)
	stl_info = function(c) return M.lighten(c.light_grey, 8) end,
}

-- Đổi độ sáng hex theo % (âm = tối đi) như base46.colors.change_hex_lightness (NvChad dùng cho St_gitIcons...)
function M.lighten(hex, percent) return require("base46.colors").change_hex_lightness(hex, percent) end

-- Giải tham chiếu: mỗi khoá thành hex. Báo lỗi khi thiếu màu, tham chiếu vòng hoặc giá trị không phải hex.
local function resolve(spec, palette)
	local c, busy = {}, {}
	local function fail(msg, ...) error(("theme(%s): " .. msg):format(palette, ...), 0) end
	setmetatable(c, {
		__index = function(_, key)
			local v = spec[key]
			if v == nil then
				fail("không có màu %q", key)
			end
			if busy[key] then
				fail("màu %q tham chiếu vòng", key)
			end
			busy[key] = true
			if type(v) == "function" then
				v = v(c)
			end
			if type(v) == "string" and not v:find("^#") then
				v = c[v]
			end
			busy[key] = nil
			if not is_hex(v) then
				fail("màu %q không phải #rrggbb: %s", key, vim.inspect(v))
			end
			rawset(c, key, v)
			return v
		end,
	})
	for key in pairs(spec) do
		local _ = c[key]
	end
	return c
end

-- ─── base46 ────────────────────────────────────────────────────────────────────
-- 16 màu ANSI = base46/term.lua (vim.g.terminal_color_* của nvim) => terminal, :terminal, tmux cùng một bảng
local TERM = {
	"base01",
	"base08",
	"base0B",
	"base0A",
	"base0D",
	"base0E",
	"base0C",
	"base05",
	"base03",
	"base08",
	"base0B",
	"base0A",
	"base0D",
	"base0E",
	"base0C",
	"base07",
}

-- Theme đang chọn (nvconfig = mặc định của NvChad/ui + lua/chadrc.lua)
function M.current() return require("nvconfig").base46.theme end
function M.transparent() return require("nvconfig").base46.transparency == true end

-- Bảng theme base46 gốc ({ base_30, base_16, type, polish_hl }): theme có sẵn của base46, hoặc lua/themes/<tên>.lua
function M.base46(name)
	name = name or M.current()
	for _, mod in ipairs({ "base46.themes." .. name, "themes." .. name }) do
		package.loaded[mod] = nil
		local ok, t = pcall(require, mod)
		if ok and type(t) == "table" and t.base_30 then
			return t
		end
	end
	error(("theme: không có theme base46 %q"):format(name), 0)
end

-- Mọi theme (base46 + lua/themes/), xếp theo tên
function M.list()
	local names, seen = {}, {}
	for _, dir in ipairs(vim.api.nvim_get_runtime_file("lua/base46/themes", true)) do
		for file in vim.fs.dir(dir) do
			seen[file:match("^(.+)%.lua$") or ""] = true
		end
	end
	for _, dir in ipairs(vim.api.nvim_get_runtime_file("lua/themes", true)) do
		for file in vim.fs.dir(dir) do
			seen[file:match("^(.+)%.lua$") or ""] = true
		end
	end
	seen[""] = nil
	for name in pairs(seen) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

-- Tên màu cho group riêng của config và template rice (scripts/themes.lua):
--   mọi khoá base_30 (black, darker_black, black2, one_bg…one_bg3, grey, light_grey, lightbg, statusline_bg,
--   nord_blue, dark_purple, pmenu_bg…) và base_16 (base00…base0F) giữ nguyên tên => template ghi đúng màu NvChad dùng
--   + "tên chung" bên dưới, cùng chỗ NvChad dùng màu đó (base46/integrations/defaults, statusline, lsp, git)
local function generic(t)
	local b, s = t.base_30, t.base_16
	local spec = {}
	for _, tb in ipairs({ s, b }) do
		for key, value in pairs(tb) do
			if type(value) == "string" and value:find("^#%x%x%x%x%x%x$") then
				spec[key] = value
			end
		end
	end
	-- Khoá base_30 vài theme thiếu (catppuccin-latte: vibrant_green)
	for key, fallback in pairs({ vibrant_green = "green", teal = "cyan", pink = "red", baby_pink = "pink", sun = "yellow" }) do
		spec[key] = spec[key] or fallback
	end
	return vim.tbl_extend("force", spec, {
		background = t.type == "light" and "light" or "dark",
		bg = b.black, -- Normal (= base00)
		fg = s.base05, -- Normal
		fg_emphasis = b.white, -- CursorLineNr, FloatTitle
		fg_secondary = function(c) return M.blend(c.fg, c.bg, 0.78) end,
		-- light_grey (Folded, NvDashButtons) nhiều theme quá mờ trên nền => kéo cho đủ tương phản 3
		fg_muted = function(c) return M.readable(b.light_grey, { c.bg, c.bg_float }, 3, c.fg) end,
		fg_faint = b.grey, -- LineNr
		gray = b.grey_fg, -- Comment
		bg_float = b.darker_black, -- NormalFloat
		bg_selection = s.base02, -- Visual
		-- Search = chữ base01 nền base0A · IncSearch/CurSearch = chữ base01 nền base09
		search_fg = s.base01,
		search_bg = s.base0A,
		cursearch_fg = s.base01,
		cursearch_bg = s.base09,
		-- base46/integrations/lsp.lua, git.lua
		error = b.red,
		warn = b.yellow,
		info = b.green,
		hint = b.purple,
		added = b.green,
		changed = b.yellow,
		removed = b.red,
		-- St_*Mode của statusline NvChad (số dòng, con trỏ, khối mode của tmux/waybar/yazi cùng màu)
		mode_normal = b.nord_blue,
		mode_insert = b.dark_purple,
		mode_visual = b.cyan,
		mode_replace = b.orange,
		mode_command = b.green,
		mode_terminal = b.green,
		mode_nterminal = b.yellow,
		mode_select = b.blue,
		mode_confirm = "teal",
		mode_other = "teal",
	})
end

-- Màu đã giải (tên chung + vai trò) của theme `name` (mặc định: theme đang chọn) và "dark" | "light"
function M.colors(name)
	name = name or M.current()
	local t = M.base46(name)
	local spec = vim.tbl_extend("force", M.roles, generic(t))
	for i, key in ipairs(TERM) do
		spec["ansi" .. (i - 1)] = t.base_16[key]
	end
	local background = spec.background
	spec.background = nil
	return resolve(spec, name), background
end

-- Group riêng của config (highlights.lua) lên trên highlight base46. Gọi sau mỗi lần base46 nạp theme.
function M.apply()
	local c = M.colors()
	package.loaded["theme.highlights"] = nil
	local ui = require("theme.highlights")
	local editor, inactive = ui.editor(c), ui.inactive(c)
	if M.transparent() then
		-- Trong suốt (glassy của base46): nền editor / split không focus => NONE, lộ nền terminal
		for _, groups in ipairs({ { editor, c.bg }, { inactive, c.bg_inactive } }) do
			for name, spec in pairs(groups[1]) do
				if type(spec) == "table" and type(spec.bg) == "string" and spec.bg:lower() == groups[2]:lower() then
					groups[1][name] = vim.tbl_extend("force", spec, { bg = "NONE" })
				end
			end
		end
	end
	for _, layer in ipairs({ { editor, 0 }, { inactive, M.inactive_ns } }) do
		for name, spec in pairs(layer[1]) do
			vim.api.nvim_set_hl(layer[2], name, type(spec) == "string" and { link = spec } or spec)
		end
	end
	vim.g.colors_name = M.current()
end

return M
