-- Chỉ setup mini.pick và mini.extra khi gọi picker hoặc vim.ui.select.
local M = {}

-- ─── Layout ──────────────────────────────────────────────────────────────────
-- Mỗi loại picker một chỗ đặt hợp nội dung. Kích thước cố định theo tỉ lệ màn hình
-- (có min/max), không co theo số mục: khung đủ lớn, không nhảy khi gõ.
--   palette  giữa-trên (files, commands, help...)
--   panel    dải ngang sát đáy, rộng hết màn hình (grep, diagnostics, refs...)
--   side     cột bên phải, cao hết màn hình, code bên trái vẫn thấy (symbols)
--   corner   góc dưới trái như menu completion (buffers, history)
--   cursor   ngay dưới/trên con trỏ (ui.select, spell)
-- Layout là hàm: mini.pick gọi lại khi resize (VimResized).

-- Style phẳng: viền là dấu cách cùng nền với picker (MiniPickBorder → MiniPickNormal).
-- Không bỏ hẳn viền vì prompt của mini.pick nằm ở title (hàng viền trên).
local FLAT = { " ", " ", " ", " ", " ", " ", " ", " " }
local BORDER = 2 -- viền (dấu cách) trên+dưới / trái+phải

-- Vùng editor còn trống (trừ tabline/statusline/cmdline): width, height, dòng đầu.
local function screen()
	local tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
	local top = tabline and 1 or 0
	local h = vim.o.lines - vim.o.cmdheight - top - (vim.o.laststatus > 0 and 1 or 0)
	return vim.o.columns, h, top
end

local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end

-- Kích thước theo tỉ lệ màn hình, kẹp trong [min, max] và không vượt màn hình.
local function size(total, ratio, lo, hi)
	local cap = total - BORDER
	return clamp(math.floor(total * ratio), math.min(lo, cap), math.min(hi, cap))
end

-- Command palette: giữa ngang, hơi lệch lên trên (tầm mắt).
local function palette(wr, wmin, wmax, hmax)
	return function()
		local W, H, top = screen()
		local w = W < 100 and W - BORDER - 2 or size(W, wr, wmin, wmax)
		local h = size(H, 0.6, 12, hmax or 24)
		return {
			anchor = "NW",
			width = w,
			height = h,
			col = math.floor((W - w - BORDER) / 2),
			row = top + math.floor((H - h - BORDER) * 0.35),
		}
	end
end

-- Dải ngang sát đáy: dòng dài (grep, path│lnum│text) đọc trọn, code phía trên vẫn thấy.
local function panel()
	local W, H, top = screen()
	return {
		anchor = "SW",
		width = W - BORDER,
		height = size(H, 0.42, 12, 22),
		col = 0,
		row = top + H,
	}
end

-- Cột phải cao hết màn hình (outline). Màn hình hẹp thì về panel.
local function side()
	local W, H, top = screen()
	if W < 120 then
		return panel()
	end
	return {
		anchor = "NE",
		width = size(W, 0.33, 40, 64),
		height = H - BORDER,
		col = W,
		row = top,
	}
end

-- Góc dưới trái, mọc từ dưới lên như menu completion.
local function corner()
	local W, H, top = screen()
	return {
		anchor = "SW",
		width = W < 100 and W - BORDER or size(W, 0.45, 70, 110),
		height = size(H, 0.5, 12, 20),
		col = 0,
		row = top + H,
	}
end

-- Popup tại con trỏ: dưới nếu đủ chỗ, không thì lên trên (neo SW để sát con trỏ).
-- Vị trí con trỏ chụp lúc mở (khi picker mở, con trỏ đã nằm trong picker).
local function at_cursor(width)
	local pos = vim.fn.screenpos(0, vim.fn.line("."), vim.fn.col("."))
	if pos.row == 0 then -- con trỏ ngoài màn hình
		return palette(0.4, 50, 80, 16)
	end
	return function()
		local W, H, top = screen()
		local w = clamp(width or 50, math.min(50, W - BORDER), W - BORDER)
		local h = math.min(12, H - BORDER)
		local below_room = top + H - pos.row -- số dòng trống dưới dòng con trỏ
		local above_room = pos.row - 1 - top
		local below = below_room >= h + BORDER or below_room >= above_room
		h = math.max(math.min(h, (below and below_room or above_room) - BORDER), 1)
		return {
			anchor = below and "NW" or "SW",
			width = w,
			height = h,
			col = clamp(pos.col - 1, 0, W - w - BORDER),
			row = below and pos.row or pos.row - 1,
		}
	end
end

local layouts = {
	files = palette(0.5, 70, 100),
	list = palette(0.6, 80, 120, 28), -- rộng hơn cho mục có mô tả (help, keymaps...)
	panel = panel,
	side = side,
	corner = corner,
}

-- Picker → layout (mặc định "files"). Hàm nhận local_opts để chọn theo scope.
local layout_of = {
	-- builtin
	buffers = "corner",
	grep = "panel",
	grep_live = "panel",
	help = "list",
	cli = "panel",
	-- extra
	buf_lines = "panel",
	diagnostic = "panel",
	lsp = function(o) return (o and o.scope == "document_symbol") and "side" or "panel" end,
	treesitter = "side",
	list = "panel",
	git_commits = "panel",
	git_hunks = "panel",
	git_branches = "list",
	keymaps = "list",
	commands = "list",
	hl_groups = "list",
	marks = "panel",
	registers = "panel",
	options = "list",
	manpages = "list",
	history = "corner",
	colorschemes = "files",
}

local function layout_for(name, local_opts)
	local l = layout_of[name] or "files"
	if type(l) == "function" then
		l = l(local_opts)
	end
	return layouts[l]
end

local function flat(layout)
	return function()
		local c = layout()
		c.border = FLAT
		return c
	end
end

local function with_layout(name, opts, local_opts)
	local config = flat(name == "spellsuggest" and at_cursor() or layout_for(name, local_opts))
	return vim.tbl_deep_extend("force", { window = { config = config } }, opts or {})
end
M.with_layout = with_layout

-- ─── Style phẳng + báo busy ────────────────────────────────────────────────────
-- Viền phẳng: nền viền = nền picker (kể cả lúc busy).
-- Không còn viền đổi màu khi busy → icon prompt đổi sang màu cảnh báo thay thế.
-- mini.pick báo busy bằng cách đổi winhighlight cửa sổ picker sang
-- FloatBorder:MiniPickBorderBusy → bắt qua OptionSet.
local prefix_hl -- định nghĩa MiniPickPromptPrefix của theme, để trả lại khi hết busy
local busy_shown = false

local function set_busy(busy)
	if busy == busy_shown then
		return
	end
	busy_shown = busy
	if busy then
		local get = function(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end
		local warn, base = get("DiagnosticWarn"), get("MiniPickNormal")
		vim.api.nvim_set_hl(0, "MiniPickPromptPrefix", { fg = warn.fg, bg = base.bg, bold = true })
	else
		vim.api.nvim_set_hl(0, "MiniPickPromptPrefix", prefix_hl or {})
	end
	vim.cmd("redraw") -- picker đang chờ getcharstr: tự vẽ lại
end

local function flat_hl()
	busy_shown = false
	prefix_hl = vim.api.nvim_get_hl(0, { name = "MiniPickPromptPrefix" }) -- giữ dạng link nếu có
	prefix_hl.default = nil -- default=true thì set_hl không ghi đè được bản busy
	if vim.tbl_isempty(prefix_hl) then
		prefix_hl = { link = "MiniPickPrompt" }
	end
	vim.api.nvim_set_hl(0, "MiniPickBorder", { link = "MiniPickNormal" })
	vim.api.nvim_set_hl(0, "MiniPickBorderBusy", { link = "MiniPickNormal" })
end

local function flat_setup()
	flat_hl()
	local g = vim.api.nvim_create_augroup("config_pick_flat", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", { group = g, callback = flat_hl })
	vim.api.nvim_create_autocmd("OptionSet", {
		group = g,
		pattern = "winhighlight",
		callback = function()
			if vim.bo.filetype ~= "minipick" then
				return
			end
			set_busy(vim.v.option_new:find("FloatBorder:MiniPickBorderBusy", 1, true) ~= nil)
		end,
	})
	vim.api.nvim_create_autocmd("User", { group = g, pattern = "MiniPickStop", callback = function() set_busy(false) end })
end

-- ─── Setup ───────────────────────────────────────────────────────────────────
function M.load()
	if not _G.MiniPick then
		require("mini.pick").setup({
			options = { use_cache = true },
			window = {
				config = flat(layouts.files),
				prompt_prefix = "  ",
				prompt_caret = "│",
			},
		})
		vim.ui.select = M.ui_select -- setup() ghi đè bằng MiniPick.ui_select, giữ bản có layout
		flat_setup()
	end
	if not _G.MiniExtra then
		require("mini.extra").setup()
	end
end

local function lazy(get)
	return setmetatable({}, {
		__index = function(_, k)
			return function(local_opts, opts)
				M.load()
				if k == "resume" then
					return get()[k]()
				end
				return get()[k](local_opts, with_layout(k, opts, local_opts))
			end
		end,
	})
end

M.builtin = lazy(function() return MiniPick.builtin end)
-- Grep live builtin (rg), mặc định literal. <C-e> literal/regex, <C-o> thêm glob.
-- use_cache tắt: items đổi theo query nên cache match của query cũ không còn đúng.
function M.grep_live(local_opts, opts)
	local_opts = vim.tbl_extend("force", { method = "plain" }, local_opts or {})
	opts = vim.tbl_deep_extend("force", { options = { use_cache = false } }, opts or {})
	return M.builtin.grep_live(local_opts, opts)
end
M.extra = lazy(function() return MiniExtra.pickers end)

-- vim.ui.select (code action, chọn LSP server...): popup tại con trỏ, rộng ≥ 50 cột
function M.ui_select(items, opts, on_choice)
	M.load()
	opts = opts or {}
	local fmt = opts.format_item or tostring
	local w = vim.fn.strdisplaywidth(opts.prompt or "") + 4
	for _, it in ipairs(items) do
		w = math.max(w, vim.fn.strdisplaywidth(fmt(it)) + 2)
	end
	local start_opts = { window = { config = flat(at_cursor(math.min(w, 80))) } }
	return MiniPick.ui_select(items, opts, on_choice, start_opts)
end

return M
