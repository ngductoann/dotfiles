-- Colorscheme tự viết: palette -> vai trò -> highlight. Tên colorscheme = tên palette.
--
--   lua/theme/palettes/<tên>.lua   màu gốc (nền, chữ, màu nhấn) của một preset
--   lua/theme/init.lua (M.roles)   vai trò: accent, error, mode_normal… trỏ tới tên màu gốc
--   lua/theme/groups/<tên>.lua     highlight gốc của theme (chép tĩnh từ bản nvim/VS Code gốc)
--   lua/theme/highlights.lua       group riêng của config (M.custom, áp sau groups/)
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
-- Terminal + tmux: `scripts/link-dotfiles.sh [<tên>]` sinh theme alacritty/ghostty/tmux từ palette và link
--   (có <tên>: đổi luôn theme cho nvim, alacritty, ghostty, tmux).
-- Sửa palette rồi chạy lại `:colorscheme <tên>` là thấy ngay (module được nạp lại mỗi lần load).
local M = {}

M.config = { colors = {}, palettes = {}, highlights = {} }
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
	accent = "blue", -- tmux (viền pane active, cờ zoom), tag nguồn [LSP] của blink
	border = "fg_muted",
	cursearch = "orange", -- nền chip kết quả tìm hiện tại (CurSearch/IncSearch)

	-- Trạng thái: diagnostic, thông báo
	error = "red",
	warn = "orange",
	info = "blue",
	hint = "purple",
	-- Git / diff / buffer đã sửa
	added = "green",
	changed = "orange",
	removed = "red",

	-- Màu mode (tmux, theo chip mode của mini.statusline trong theme gốc): normal, copy mode, sync panes;
	-- command: tag nguồn [CMD] của blink
	mode_normal = "accent",
	mode_visual = "purple",
	mode_replace = "red",
	mode_command = "fg_emphasis",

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
	bg_diff_add = function(c) return M.blend(c.added, c.bg, 0.15) end,
	bg_diff_delete = function(c) return M.blend(c.removed, c.bg, 0.14) end,
	bg_diff_change = function(c) return M.blend(c.blue, c.bg, 0.10) end,
	bg_diff_text = function(c) return M.blend(c.blue, c.bg, 0.15) end,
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

function M.load(palette)
	palette = palette or "onedark"
	local c, background = M.colors(palette)

	vim.o.termguicolors = true
	if vim.o.background ~= background then
		vim.g.colors_name = nil -- tránh đổi 'background' kích nạp lại colorscheme cũ
		vim.o.background = background
	end
	vim.cmd.highlight("clear")
	vim.g.colors_name = palette
	M.palette = palette

	package.loaded["theme.highlights"] = nil
	local theme = require("theme.highlights")
	local user = M.config.highlights
	if type(user) == "function" then
		user = user(c)
	end
	user = user or {}
	local set = function(group, spec, ns) vim.api.nvim_set_hl(ns or 0, group, type(spec) == "string" and { link = spec } or spec) end

	local groups = vim.api.nvim_get_runtime_file(("lua/theme/groups/%s.lua"):format(palette), false)[1]
	if not groups then
		error(("theme(%s): thiếu lua/theme/groups/%s.lua"):format(palette, palette), 0)
	end
	-- loadfile (không dofile): vim.loader cache bytecode theo mtime => sửa file vẫn nạp lại ngay
	for group, spec in pairs(assert(loadfile(groups))()(c)) do
		set(group, spec)
	end
	local hl = function(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end
	for group, spec in pairs(theme.custom(c, hl)) do
		set(group, spec)
	end
	for group, spec in pairs(user) do
		set(group, spec)
	end
	for group, spec in pairs(theme.inactive(c)) do
		set(group, spec, M.inactive_ns)
	end
end

function M.setup(opts)
	M.config = vim.tbl_deep_extend("force", M.config, opts or {})
	-- highlights có thể là function: không deep-merge, thay luôn
	if opts and opts.highlights ~= nil then
		M.config.highlights = opts.highlights
	end
	if M.palette and vim.g.colors_name == M.palette then
		M.load(M.palette)
	end
end

return M
