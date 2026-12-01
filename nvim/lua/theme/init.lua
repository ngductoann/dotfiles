-- Colorscheme tự viết: palette -> vai trò -> highlight. Tên colorscheme = tên palette.
--
--   lua/theme/palettes/<tên>.lua   màu gốc (nền, chữ, màu nhấn) của một preset
--   lua/theme/init.lua (M.roles)   vai trò: accent, error, mode_normal… trỏ tới tên màu gốc
--   lua/theme/groups/<tên>.lua     highlight gốc của theme (chép tĩnh từ bản nvim/VS Code gốc)
--   lua/theme/syntax.lua           cân bằng độ nhấn cú pháp từ groups/
--   lua/theme/highlights.lua       giao diện chung cho mọi preset
--   colors/<tên>.lua               một dòng: require("theme").load("<tên>")
--
-- Đổi màu (gọi trước `colorscheme`, hoặc sau đó cũng được: tự nạp lại):
--   require("theme").setup({
--     colors = { accent = "#e5c07b", warn = "yellow" },         -- mọi palette; giá trị: hex, tên màu khác, function(c)
--     palettes = { onedark = { bg = "#0b0c0f" } },             -- chỉ một palette
--     highlights = function(c) return { Comment = { fg = c.fg_muted } } end, -- hoặc bảng; ghi đè cả group
--   })
-- Thêm preset: tạo lua/theme/palettes/<tên>.lua (đủ tên chung như phần "Tên chung" ở các palette có sẵn),
--   lua/theme/groups/<tên>.lua và colors/<tên>.lua chứa `require("theme").load("<tên>")`, rồi `:colorscheme <tên>`.
-- App khác: `scripts/link-dotfiles.sh [<tên>]` sinh theme cho mọi app từ palette và link
--   (có <tên>: đổi luôn theme cho tất cả, kể cả nvim).
-- Sửa palette rồi chạy lại `:colorscheme <tên>` là thấy ngay (module được nạp lại mỗi lần load).
local M = {}

-- transparent: nền editor (mọi group có bg = nền palette, và nền split không focus) thành NONE => lộ nền
--   terminal (Alacritty opacity). Float/popup/chip vẫn giữ nền riêng cho dễ đọc.
M.config = { colors = {}, palettes = {}, highlights = {}, transparent = false }
-- Namespace nền split file không focus (gắn từng cửa sổ ở config/autocmds.lua, màu ở highlights.lua M.inactive)
M.inactive_ns = vim.api.nvim_create_namespace("user_inactive")

-- Pha màu: a*t + b*(1-t) (hex "#rrggbb")
function M.blend(a, b, t)
	local function ch(c, i) return tonumber(c:sub(i, i + 1), 16) end
	local out = "#"
	for _, i in ipairs({ 2, 4, 6 }) do
		out = out .. ("%02x"):format(math.floor(ch(a, i) * t + ch(b, i) * (1 - t) + 0.5))
	end
	return out
end

-- Vai trò mặc định, dùng chung cho mọi palette. Giá trị: tên màu khác, hex, hoặc function(c) -> hex.
M.roles = {
	-- UI
	accent = "blue", -- tmux (viền pane active, cờ zoom), ký tự khớp trong menu Blink
	border = "fg_muted",
	-- Viền cửa sổ focus của i3 + khung rofi: accent dịu về phía nền, 2px màu nhấn thuần quá gắt trên nền tối
	border_active = function(c) return M.blend(c.accent, c.bg, 0.6) end,
	cursearch = "orange", -- nền chip kết quả tìm hiện tại (CurSearch/IncSearch)
	bg_inactive = function(c) return M.blend(c.fg, c.bg, 0.03) end,
	bg_float = function(c) return M.blend(c.fg, c.bg, 0.06) end,
	bg_line = function(c) return M.blend(c.fg, c.bg, 0.08) end,
	bg_selected = function(c) return M.blend(c.accent, c.bg_float, 0.18) end,
	bg_selection = function(c) return M.blend(c.mode_visual, c.bg, 0.3) end,
	bg_search_match = function(c) return M.blend(c.cursearch, c.bg, 0.19) end,
	bg_search_current = function(c) return M.blend(c.cursearch, c.bg, 0.31) end,

	-- Trạng thái: diagnostic, thông báo
	error = "red",
	warn = "orange",
	info = "blue",
	hint = "purple",
	-- Git / diff / buffer đã sửa
	added = "green",
	changed = "orange",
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

	-- Nền pha từ màu nhấn để giữ độ tương phản của chữ trên diff
	bg_diff_add = function(c) return M.blend(c.added, c.bg, 0.2) end,
	bg_diff_delete = function(c) return M.blend(c.removed, c.bg, 0.19) end,
	bg_diff_change = function(c) return M.blend(c.changed, c.bg, 0.14) end,
	bg_diff_text = function(c) return M.blend(c.changed, c.bg, 0.3) end,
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
			if type(v) ~= "string" or not v:find("^#%x%x%x%x%x%x$") then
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

-- Màu đã giải của palette, không áp highlight (vd. dùng cho statusline/plugin khác).
function M.colors(palette)
	palette = palette or M.palette or "onedark"
	local module = "theme.palettes." .. palette
	package.loaded[module] = nil
	local spec = vim.tbl_extend("force", M.roles, require(module), M.config.colors, M.config.palettes[palette] or {})
	local background = spec.background or "dark"
	spec.background = nil
	return resolve(spec, palette), background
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

-- Đọc màu từ các lớp đang dựng. Group vắng mặt kế thừa mặc định của Neovim.
local function foreground(groups, names, name)
	local seen = {}
	while name do
		local key = name:lower()
		if seen[key] then
			return
		end
		seen[key] = true
		local spec = groups[names[key]] or vim.api.nvim_get_hl(0, { name = name, create = false })
		if type(spec) == "string" then
			name = spec
		elseif spec.link then
			name = spec.link
		else
			return type(spec.fg) == "number" and ("#%06x"):format(spec.fg) or spec.fg
		end
	end
end

function M.is_active() return M.palette ~= nil and vim.g.colors_name == M.palette end

function M.load(palette)
	palette = palette or "onedark"
	local c, background = M.colors(palette)
	local groups = vim.api.nvim_get_runtime_file(("lua/theme/groups/%s.lua"):format(palette), false)[1]
	if not groups then
		error(("theme(%s): thiếu lua/theme/groups/%s.lua"):format(palette, palette), 0)
	end
	-- loadfile dùng cache theo mtime của vim.loader.
	local base = assert(loadfile(groups))()(c)
	package.loaded["theme.syntax"] = nil
	package.loaded["theme.highlights"] = nil
	local syntax = require("theme.syntax")
	local ui = require("theme.highlights")
	local user = M.config.highlights
	if type(user) == "function" then
		user = user(c)
	end

	vim.o.termguicolors = true
	if vim.o.background ~= background then
		vim.g.colors_name = nil -- tránh đổi 'background' kích nạp lại colorscheme cũ
		vim.o.background = background
	end
	vim.cmd.highlight("clear")

	-- Preset → cú pháp → giao diện → tùy chỉnh. Lớp sau thay cả group.
	local editor, names = {}, {}
	local function fg(name) return foreground(editor, names, name) end
	overlay(editor, names, base)
	overlay(editor, names, syntax.groups(c, base, fg))
	overlay(editor, names, ui.custom(c, base, fg))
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
	apply(editor)
	apply(inactive, M.inactive_ns)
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
