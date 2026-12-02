-- Màu dùng chung cho nvim và rice, nguồn duy nhất = theme base46 (NvChad/base46) đang chọn ở lua/chadrc.lua.
--
--   base46 (plugins/nvchad.lua)   highlight của nvim: theme + integration (compile ra stdpath("data")/base46/)
--   lua/theme/init.lua            base_30/base_16 của theme base46 => "Tên chung" (bg, fg, red, ansi0–15…) + vai trò
--                                 (M.roles: accent, bar_accent, mode_*…) cho group riêng của config và app khác
--   lua/theme/highlights.lua      group RIÊNG của config (chip diagnostic/notify, icon blink, số dòng theo mode…),
--                                 đặt sau base46 mỗi lần nạp theme (User NvThemeReload)
--
-- Đổi theme: <leader>th (theme picker của NvChad, đổi luôn cả rice), hoặc `scripts/link-dotfiles.sh <tên>`.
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

M.roles = {
	-- UI
	accent = "blue",
	-- Thiết kế chung mọi app (nvim, tmux, sway, waybar, yazi, fuzzel, dunst, fzf, lazygit, btop, GTK):
	--   popup/float KHÔNG viền nét: tự tách khỏi nền bằng bg_float (pha 8% chữ vào nền), viền nếu bắt buộc phải có = border (mờ)
	--   mục chọn trong danh sách = bg_selected: xám trung tính sáng hơn nền float, chữ đậm (không pha màu nhấn)
	--   màu nhấn trên UI (ký tự khớp, prompt, tab/workspace hiện tại, tiêu đề) = bar_accent, không phải accent:
	--   accent cùng tông đỏ với error => trông như báo lỗi và chói
	border = "fg_faint",
	-- Viền cửa sổ focus của sway / pane tmux: bar_accent dịu về phía nền, 2px màu nhấn thuần quá gắt trên nền tối
	border_active = function(c) return M.blend(c.bar_accent, c.bg, 0.6) end,
	cursearch = "orange", -- nền chip kết quả tìm hiện tại (CurSearch/IncSearch)
	-- Thanh trạng thái (nvim statusline/winbar, tmux, waybar, yazi): kiểu "viên thuốc" bo tròn, 3 cấp nhấn
	--   khối đặc (màu mode, chữ nền): mode / session / host / vị trí, và cảnh báo (REC, SYNC, urgent)
	--   khối nhạt (bar_soft, chữ bar_soft_fg): mục đang chọn (tab tmux, workspace, file winbar, tab yazi)
	--   còn lại chữ trung tính thẳng trên nền: icon bar_icon (mờ) + giá trị bar_label, tên file / đồng hồ = bar_title đậm
	bar_label = "fg_secondary",
	bar_title = "fg_emphasis",
	-- Màu nhấn của thanh trạng thái: accent, trừ khi accent cùng tông với error (accent đỏ => trông như đang báo
	-- lỗi) thì lấy màu nhấn khác đầu tiên đủ xa error (M.hue_distance)
	bar_accent = function(c)
		for _, key in ipairs({ "accent", "yellow", "blue", "green", "purple" }) do
			if M.hue_distance(c[key], c.error) >= 0.6 then
				return c[key]
			end
		end
		return c.accent
	end,
	bar_icon = function(c) return M.blend(c.bar_label, c.bg, 0.62) end, -- icon trước giá trị: bar_label dịu về nền
	-- Viên thuốc nhạt của mục đang chọn: bar_accent pha vào nền, chữ bar_accent kéo cho đủ tương phản (bản light: tối đi)
	bar_soft = function(c) return M.blend(c.bar_accent, c.bg, 0.2) end,
	bar_soft_fg = function(c) return M.readable(c.bar_accent, { c.bar_soft }, 4.5, c.fg_emphasis) end,
	bg_inactive = function(c) return M.blend(c.fg, c.bg, 0.03) end,
	bg_float = function(c) return M.blend(c.fg, c.bg, 0.08) end,
	bg_line = function(c) return M.blend(c.fg, c.bg, 0.08) end,
	bg_selected = function(c) return M.blend(c.fg, c.bg_float, 0.12) end,
	bg_selection = function(c) return M.blend(c.mode_visual, c.bg, 0.3) end,
	bg_search_match = function(c) return M.tint(c.cursearch, c.bg, 0.2) end,
	bg_search_current = function(c) return M.blend(c.cursearch, c.bg, 0.31) end,
	fg_search_current = "fg_emphasis", -- chữ trên bg_search_current

	-- Trạng thái: diagnostic, thông báo
	error = "red",
	warn = "orange",
	info = "blue",
	hint = "purple",
	-- Git / diff / buffer đã sửa
	added = "green",
	changed = "blue",
	removed = "red",

	-- Màu mode cho statusline, con trỏ, số dòng và trạng thái tmux tương ứng.
	mode_normal = "accent",
	mode_insert = "blue",
	mode_visual = "purple",
	mode_replace = "red",
	mode_command = "fg_emphasis",
	mode_other = "hint",

	-- 16 màu ANSI: 0–7 thường, 8–15 sáng (base46 ghi đè bằng bảng TERM bên dưới)
	ansi0 = "bg",
	ansi1 = "red",
	ansi2 = "green",
	ansi3 = "yellow",
	ansi4 = "blue",
	ansi5 = "purple",
	ansi6 = "cyan",
	ansi7 = "fg",
	ansi8 = "gray",
	ansi9 = "red",
	ansi10 = "green",
	ansi11 = "yellow",
	ansi12 = "blue",
	ansi13 = "purple",
	ansi14 = "cyan",
	ansi15 = "fg_emphasis",
}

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

local function lin_to_srgb(x)
	x = math.max(0, math.min(1, x))
	return x <= 0.0031308 and x * 12.92 or 1.055 * x ^ (1 / 2.4) - 0.055
end
local function cbrt(x) return x < 0 and -((-x) ^ (1 / 3)) or x ^ (1 / 3) end

local function to_oklch(hex)
	local function ch(i) return srgb_to_lin(tonumber(hex:sub(i, i + 1), 16) / 255) end
	local r, g, b = ch(2), ch(4), ch(6)
	local l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
	local m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	local s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
	local L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
	local A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
	local B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
	return L, math.sqrt(A * A + B * B), math.atan2(B, A)
end

local function from_oklch(L, C, h)
	local A, B = C * math.cos(h), C * math.sin(h)
	local l = (L + 0.3963377774 * A + 0.2158037573 * B) ^ 3
	local m = (L - 0.1055613458 * A - 0.0638541728 * B) ^ 3
	local s = (L - 0.0894841775 * A - 1.2914855480 * B) ^ 3
	local r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
	local g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
	local b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
	return ("#%02x%02x%02x"):format(
		math.floor(lin_to_srgb(r) * 255 + 0.5),
		math.floor(lin_to_srgb(g) * 255 + 0.5),
		math.floor(lin_to_srgb(b) * 255 + 0.5)
	)
end

-- Nền nhuộm: tông của `color` phủ lên nền `bg` với mức `s` (0–1), tính trong OKLCH: độ sáng lệch khỏi nền và chroma
--   tăng theo s, hue giữ nguyên. Dùng cho nền tìm kiếm/diff/chip thay cho blend: pha sRGB một màu chữ (tối, bản
--   light) vào nền sáng chỉ ra xám đục, và trên nền có tông thì xanh lá thành nâu
function M.tint(color, bg, s)
	local Lb = to_oklch(bg)
	local _, C, h = to_oklch(color)
	local dL = Lb < 0.5 and 0.6 or -0.3
	return from_oklch(Lb + dL * s, math.min(C, 0.13) * s * 2.2, h)
end

-- Khoảng cách tông màu (radian 0–π, hue OKLCH) giữa hai hex
function M.hue_distance(a, b)
	local _, _, ha = to_oklch(a)
	local _, _, hb = to_oklch(b)
	local d = math.abs(ha - hb) % (2 * math.pi)
	return math.min(d, 2 * math.pi - d)
end

-- Nền tối hơn chữ (bản dark), xét trên màu đã giải
function M.is_dark(c) return to_oklch(c.bg) < to_oklch(c.fg) end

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

-- "Tên chung" từ base_30/base_16, cùng chỗ NvChad dùng màu đó (base46/integrations/defaults, statusline, lsp, git)
-- => rice trông như nvim: float = NormalFloat, selection = Visual, mode = St_*Mode của statusline…
local function generic(t)
	local b, s = t.base_30, t.base_16
	local spec = {
		background = t.type == "light" and "light" or "dark",
		bg = b.black, -- Normal (= base00)
		fg = s.base05, -- Normal
		fg_emphasis = b.white, -- CursorLineNr, FloatTitle
		fg_secondary = function(c) return M.blend(c.fg, c.bg, 0.78) end,
		-- light_grey (Folded, NvDashButtons) nhiều theme quá mờ trên nền => kéo cho đủ tương phản 3
		fg_muted = function(c) return M.readable(b.light_grey, { c.bg, c.bg_float }, 3, c.fg) end,
		fg_faint = b.grey, -- LineNr
		gray = b.grey_fg, -- Comment
		bg_raised = b.one_bg, -- Pmenu
		bg_line = b.black2, -- CursorLine
		bg_float = b.darker_black, -- NormalFloat
		bg_selected = b.one_bg2,
		bg_selection = s.base02, -- Visual
		red = b.red,
		orange = b.orange,
		yellow = b.yellow,
		green = b.green,
		cyan = b.cyan,
		blue = b.blue,
		purple = b.purple,
		teal = b.teal or b.cyan,
		pink = b.pink or b.red,
		-- IncSearch = nền base09 chữ base01
		cursearch = s.base09,
		bg_search_current = s.base09,
		fg_search_current = s.base01,
		-- base46/integrations/lsp.lua, git.lua
		error = b.red,
		warn = b.yellow,
		info = b.green,
		hint = b.purple,
		added = b.green,
		changed = b.yellow,
		removed = b.red,
		-- St_*Mode của statusline NvChad (số dòng, con trỏ, khối session tmux cùng màu)
		mode_normal = b.nord_blue,
		mode_insert = b.dark_purple,
		mode_visual = b.cyan,
		mode_replace = b.orange,
		mode_command = b.green,
		mode_other = b.teal or b.cyan,
	}
	for i, key in ipairs(TERM) do
		spec["ansi" .. (i - 1)] = s[key]
	end
	return spec
end

-- Màu đã giải (tên chung + vai trò) của theme `name` (mặc định: theme đang chọn) và "dark" | "light"
function M.colors(name)
	name = name or M.current()
	local spec = vim.tbl_extend("force", M.roles, generic(M.base46(name)))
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
