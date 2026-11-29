-- Chỉ setup mini.pick và mini.extra khi gọi picker hoặc vim.ui.select.
local M = {}

-- ─── Layout ──────────────────────────────────────────────────────────────────
-- Vùng editor còn trống (trừ tabline/statusline/cmdline): width, height, dòng đầu.
local function screen()
	local tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
	local top = tabline and 1 or 0
	local h = vim.o.lines - vim.o.cmdheight - top - (vim.o.laststatus > 0 and 1 or 0)
	return vim.o.columns, h, top
end

local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end

-- Khung giữa màn hình, kích thước theo tỉ lệ + giới hạn min/max.
-- Trả về hàm để mini.pick tính lại khi resize (VimResized).
local function centered(wr, hr, wmin, wmax, hmin, hmax)
	return function()
		local W, H, top = screen()
		-- trừ 2 cho viền
		local w = clamp(math.floor(W * wr), math.min(wmin, W - 2), math.min(wmax, W - 2))
		local h = clamp(math.floor(H * hr), math.min(hmin, H - 2), math.min(hmax, H - 2))
		return {
			anchor = "NW",
			width = w,
			height = h,
			col = math.floor((W - w - 2) / 2),
			-- hơi lệch lên trên (tầm mắt), giống command palette
			row = top + math.floor((H - h - 2) * 0.4),
		}
	end
end

-- Popup nhỏ ngay dưới (hoặc trên nếu hết chỗ) con trỏ, cao vừa số mục.
local function at_cursor(n_items, width)
	local W, H, top = screen()
	local w = clamp(width or 40, math.min(20, W - 2), W - 2)
	local h = clamp(n_items or 10, 1, math.min(12, H - 2))
	local pos = vim.fn.screenpos(0, vim.fn.line("."), vim.fn.col("."))
	local row, col = pos.row, pos.col -- 1-based, dòng của con trỏ
	if row == 0 then
		return centered(0.4, 0.4, 40, 80, 8, 16)()
	end
	local below = row + h + 2 <= top + H
	return {
		anchor = "NW",
		width = w,
		height = h,
		col = clamp(col - 1, 0, W - w - 2),
		row = below and row or math.max(top, row - h - 3),
	}
end

local layouts = {
	files = centered(0.5, 0.55, 60, 100, 10, 25),
	wide = centered(0.85, 0.75, 80, 180, 12, 40),
	list = centered(0.65, 0.6, 70, 130, 10, 30),
}

-- Picker → layout (mặc định "files")
local layout_of = {
	-- builtin
	grep = "wide",
	grep_live = "wide",
	help = "list",
	cli = "wide",
	-- extra
	buf_lines = "wide",
	diagnostic = "wide",
	lsp = "wide",
	treesitter = "wide",
	list = "wide",
	git_commits = "wide",
	git_hunks = "wide",
	git_branches = "list",
	keymaps = "wide",
	commands = "list",
	hl_groups = "list",
	marks = "wide",
	registers = "wide",
	options = "list",
	manpages = "list",
	history = "list",
	colorschemes = "list",
}

local function layout_for(name) return layouts[layout_of[name] or "files"] end

local function with_layout(name, opts)
	if name == "spellsuggest" then
		local word = vim.fn.expand("<cword>")
		local n = #vim.fn.spellsuggest(word, 25)
		return vim.tbl_deep_extend("force", { window = { config = at_cursor(n, 36) } }, opts or {})
	end
	return vim.tbl_deep_extend("force", { window = { config = layout_for(name) } }, opts or {})
end
M.with_layout = with_layout

-- ─── Setup ───────────────────────────────────────────────────────────────────
function M.load()
	if not _G.MiniPick then
		require("mini.pick").setup({
			options = { use_cache = true },
			window = {
				config = layouts.files,
				prompt_prefix = "  ",
				prompt_caret = "│",
			},
		})
		vim.ui.select = M.ui_select -- setup() ghi đè bằng MiniPick.ui_select, giữ bản có layout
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
				return get()[k](local_opts, with_layout(k, opts))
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

-- vim.ui.select (code action, chọn LSP server...): popup tại con trỏ, vừa nội dung
function M.ui_select(items, opts, on_choice)
	M.load()
	opts = opts or {}
	local fmt = opts.format_item or tostring
	local w = vim.fn.strdisplaywidth(opts.prompt or "") + 4
	for _, it in ipairs(items) do
		w = math.max(w, vim.fn.strdisplaywidth(fmt(it)) + 2)
	end
	local start_opts = { window = { config = at_cursor(#items, math.min(w, 80)) } }
	return MiniPick.ui_select(items, opts, on_choice, start_opts)
end

return M
