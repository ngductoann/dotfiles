-- Colorscheme tĩnh: port từ colorscheme gốc (gruvbox.nvim, kanagawa.nvim, everforest, catppuccin/nvim, tokyonight.nvim,
-- nightfox.nvim). Tên colorscheme = tên palette.
--
--   lua/theme/palettes/<tên>.lua   bảng màu gốc chép nguyên văn (`upstream`, đúng cấu trúc của plugin gốc) + `groups`
--                                  (họ highlight) + "Tên chung" (bg, fg, accent, ansi0–15…) cho app khác và group
--                                  riêng của config
--   lua/theme/groups/<họ>.lua      highlight gốc của plugin (chép nguyên văn): function(c, upstream) -> bảng group
--   lua/theme/init.lua (M.roles)   vai trò mặc định: accent, error, mode_normal… trỏ tới tên màu chung
--   lua/theme/highlights.lua       group riêng của config (statusline, winbar, picker, quickfix…) đè lên groups/
--   colors/<tên>.lua               một dòng: require("theme").load("<tên>")
--
-- Đổi màu (gọi trước `colorscheme`, hoặc sau đó cũng được: tự nạp lại). Chỉ đổi tên chung/vai trò (group riêng của
-- config + app khác); màu cú pháp là của theme gốc, sửa ở `upstream` trong palette:
--   require("theme").setup({
--     colors = { accent = "#e5c07b", warn = "yellow" },         -- mọi palette; giá trị: hex, tên màu khác, function(c)
--     palettes = { gruvbox = { accent = "#8ec07c" } },  -- chỉ một palette
--     highlights = function(c) return { Comment = { fg = c.fg_muted } } end, -- hoặc bảng; ghi đè cả group
--   })
-- Thêm preset: tạo lua/theme/palettes/<tên>.lua (như các palette có sẵn: upstream + groups + đủ "Tên chung"),
--   lua/theme/groups/<họ>.lua nếu là họ mới, và colors/<tên>.lua chứa `require("theme").load("<tên>")`.
-- App khác: `scripts/link-dotfiles.sh [<tên>]` sinh theme cho mọi app từ palette và link
--   (có <tên>: đổi luôn theme cho tất cả, kể cả nvim).
-- Sửa palette rồi chạy lại `:colorscheme <tên>` là thấy ngay (module được nạp lại mỗi lần load).
local M = {}

M.default = "gruvbox"

-- transparent: nền editor (mọi group có bg = nền palette, và nền split không focus) thành NONE => lộ nền
--   terminal (background-opacity của Ghostty, nvim/init.lua đọc). Float/popup/chip vẫn giữ nền riêng cho dễ đọc.
M.config = { colors = {}, palettes = {}, highlights = {}, transparent = false }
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

-- Vai trò mặc định, dùng chung cho mọi palette. Giá trị: tên màu khác, hex, hoặc function(c) -> hex.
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

	-- 16 màu ANSI (alacritty, ghostty; không dùng :terminal): 0–7 thường, 8–15 sáng. Palette có bảng ANSI riêng thì ghi đè.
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

-- Màu đã giải của palette (tên chung + vai trò), không áp highlight (vd. dùng cho statusline/plugin khác).
-- Trả thêm `meta` = { groups = họ highlight, upstream = bảng màu gốc của plugin } (không giải: cấu trúc riêng của plugin).
function M.colors(palette)
	palette = palette or M.palette or M.default
	local module = "theme.palettes." .. palette
	package.loaded[module] = nil
	local spec = vim.tbl_extend("force", M.roles, require(module), M.config.colors, M.config.palettes[palette] or {})
	local background = spec.background or "dark"
	local meta = { groups = spec.groups, upstream = spec.upstream }
	spec.background, spec.groups, spec.upstream = nil, nil, nil
	return resolve(spec, palette), background, meta
end

-- Highlight gốc của plugin (lua/theme/groups/<họ>.lua). { link = "X" } không kèm thuộc tính khác => chuỗi "X"
-- (highlights.lua lần theo link dạng chuỗi để lấy màu)
local function upstream_groups(c, meta, palette)
	if not meta.groups then
		error(("theme(%s): palette thiếu `groups`"):format(palette), 0)
	end
	local module = "theme.groups." .. meta.groups
	package.loaded[module] = nil
	local groups = {}
	for name, spec in pairs(require(module)(c, meta.upstream)) do
		local only_link = type(spec) == "table" and spec.link ~= nil and next(spec, (next(spec))) == nil
		groups[name] = only_link and spec.link or spec
	end
	return groups
end

local function apply(groups, ns)
	for name, spec in pairs(groups) do
		vim.api.nvim_set_hl(ns or 0, name, type(spec) == "string" and { link = spec } or spec)
	end
end

-- Neovim dùng chung một group cho các tên chỉ khác chữ hoa/thường.
local function overlay(groups, names, layer)
	local keys = vim.tbl_keys(layer)
	table.sort(keys)
	for _, name in ipairs(keys) do
		local key = name:lower()
		local canonical = names[key] or name
		names[key] = canonical
		groups[canonical] = layer[name]
	end
end

function M.is_active() return M.palette ~= nil and vim.g.colors_name == M.palette end

-- Đặt 'background' rồi xoá highlight cũ (trước khi dựng: group vắng mặt đọc mặc định của Neovim, không phải theme cũ)
local function reset(background)
	vim.o.termguicolors = true
	if vim.o.background ~= background then
		vim.g.colors_name = nil -- tránh đổi 'background' kích nạp lại colorscheme cũ
		vim.o.background = background
	end
	vim.cmd.highlight("clear")
end

-- Dựng toàn bộ highlight của một palette:
--   { editor = {...}, inactive = {...}, background = "dark"|"light", term = { ansi0..15 }, groups = "<họ>" }
local function build(palette)
	local c, background, meta = M.colors(palette)
	local base = upstream_groups(c, meta, palette)
	package.loaded["theme.highlights"] = nil
	local ui = require("theme.highlights")
	local user = M.config.highlights
	if type(user) == "function" then
		user = user(c)
	end
	reset(background)

	-- groups/ (highlight gốc) → highlights.lua (group riêng của config) → tùy chỉnh (setup highlights). Lớp sau thay cả group.
	local editor, names = {}, {}
	overlay(editor, names, ui.editor(c, base))
	overlay(editor, names, user or {})
	local inactive = ui.inactive(c)
	if M.config.transparent then
		local function clear(groups, bg)
			for name, spec in pairs(groups) do
				if type(spec) == "table" and type(spec.bg) == "string" and spec.bg:lower() == bg:lower() then
					groups[name] = vim.tbl_extend("force", spec, { bg = "NONE" })
				end
			end
		end
		clear(editor, c.bg)
		clear(inactive, c.bg_inactive)
	end
	local term = {}
	for i = 0, 15 do
		term[i + 1] = c["ansi" .. i]
	end
	return { editor = editor, inactive = inactive, background = background, term = term, groups = meta.groups }
end

-- Cache: dựng highlight (giải màu + nâng tương phản) chỉ phụ thuộc palette, M.config, phiên bản nvim và file theme mà
--   palette dùng (init.lua, highlights.lua, palettes/<tên>.lua, groups/<họ>.lua + groups/<họ>/) => lưu ra
--   stdpath("cache")/theme/<tên>.mpack kèm khoá = các yếu tố đó (mtime + size file); sửa palette/highlights là tự dựng
--   lại. Cache ghi cả họ (`groups`) => khoá chỉ stat file của họ đó, không quét cả groups/. Config có function
--   (colors/highlights dạng function) => không cache. Xoá cache: :lua require("theme").clear_cache()
-- Khoá là chuỗi thô, không băm: lần gọi đầu vim.fn.sha256 tốn ~3ms, vim.version() ~1ms (api_info) — quá đắt khi cả
--   startup chỉ ~20ms.
local theme_dir = debug.getinfo(1, "S").source:sub(2):match("(.*)/")
local cache_dir = vim.fn.stdpath("cache") .. "/theme"

-- Chuỗi ổn định (khoá sắp xếp) của giá trị; nil nếu có function
local function serialize(v)
	local t = type(v)
	if t == "function" then
		return nil
	elseif t ~= "table" then
		return t == "string" and ("%q"):format(v) or tostring(v)
	end
	local keys = vim.tbl_keys(v)
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for _, k in ipairs(keys) do
		local s = serialize(v[k])
		if not s then
			return nil
		end
		out[#out + 1] = tostring(k) .. "=" .. s
	end
	return "{" .. table.concat(out, ",") .. "}"
end

-- `family`: họ highlight của palette (groups/<họ>); nil => không cache
local function cache_key(palette, family)
	local config = serialize(M.config)
	if not config or type(family) ~= "string" then
		return nil
	end
	-- Dòng đầu của :version ("NVIM v0.13.0-dev-2231+g…"): đổi theo cả bản build nightly
	local parts = { palette, config, vim.fn.execute("version"):match("NVIM v[^\n]+") or "" }
	local files = { "init.lua", "highlights.lua", "palettes/" .. palette .. ".lua", "groups/" .. family .. ".lua" }
	for name, kind in vim.fs.dir(theme_dir .. "/groups/" .. family, { depth = 2 }) do -- file con của họ (nếu có)
		if kind == "file" then
			files[#files + 1] = "groups/" .. family .. "/" .. name
		end
	end
	table.sort(files)
	for _, f in ipairs(files) do
		local st = vim.uv.fs_stat(theme_dir .. "/" .. f)
		parts[#parts + 1] = f .. ":" .. (st and (st.mtime.sec .. "." .. st.mtime.nsec .. ":" .. st.size) or "-")
	end
	return table.concat(parts, "\n")
end

local function read_cache(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local ok, data = pcall(vim.mpack.decode, f:read("a"))
	f:close()
	return ok and type(data) == "table" and data or nil
end

local function write_cache(path, data)
	vim.fn.mkdir(cache_dir, "p")
	local f = io.open(path, "wb")
	if f then
		f:write(vim.mpack.encode(data))
		f:close()
	end
end

function M.clear_cache() vim.fn.delete(cache_dir, "rf") end

function M.load(palette)
	palette = palette or M.default
	local path = cache_dir .. "/" .. palette .. ".mpack"
	local data = read_cache(path)
	if data and data.key ~= nil and data.key == cache_key(palette, data.groups) then
		reset(data.background)
	else
		data = build(palette)
		data.key = cache_key(palette, data.groups)
		if data.key then
			write_cache(path, data)
		end
	end
	apply(data.editor)
	apply(data.inactive, M.inactive_ns)
	-- :terminal dùng cùng 16 màu ANSI với alacritty/ghostty (= màu terminal của theme gốc)
	for i, color in ipairs(data.term or {}) do
		vim.g["terminal_color_" .. (i - 1)] = color
	end
	M.palette = palette
	vim.g.colors_name = palette
end

function M.setup(opts)
	M.config = vim.tbl_deep_extend("force", M.config, opts or {})
	-- highlights có thể là function: không deep-merge, thay luôn
	if opts and opts.highlights ~= nil then
		M.config.highlights = opts.highlights
	end
	if M.is_active() then
		vim.cmd.colorscheme(M.palette)
	end
end

return M
