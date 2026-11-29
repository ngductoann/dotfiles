-- Chỉ setup mini.pick và mini.extra khi gọi picker hoặc vim.ui.select.
local M = {}
local frame = 2 -- số hàng/cột viền, gồm cả hai cạnh

-- Chừa chỗ cho tabline, statusline và command line.
local function screen()
	local tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
	local top = tabline and 1 or 0
	local bottom = vim.o.lines - vim.o.cmdheight - (vim.o.laststatus > 0 and 1 or 0)
	return vim.o.columns, top, bottom
end

local function fit(wanted, space) return math.max(1, math.min(wanted, space)) end

local function window(anchor, width, height, row, col)
	return { anchor = anchor, border = "rounded", width = width, height = height, row = row, col = col }
end

local function centered(wide)
	return function()
		local columns, top, bottom = screen()
		local rows = bottom - top
		local width = wide and math.min(math.max(80, math.floor(columns * 0.88)), 136)
			or math.min(math.max(64, math.floor(columns * 0.68)), 96)
		width = fit(width, columns - frame - 2)
		local height = fit(math.min(20, math.floor(rows * 0.52)), rows - frame)
		local col = math.max(0, math.floor((columns - width - frame) / 2))
		local row = top + math.max(0, math.floor((rows - height - frame) / 3))
		return window("NW", width, height, row, col)
	end
end

local function bottom_aligned(corner)
	return function()
		local columns, top, bottom = screen()
		local width = corner and math.min(80, math.max(52, math.floor(columns * 0.55))) or columns
		local rows = bottom - top
		local height = math.min(corner and 15 or 20, math.floor(rows * 0.45))
		return window("SW", fit(width, columns - frame - 2), fit(height, rows - frame), bottom, 1)
	end
end

local palette = centered(false)
local wide_palette = centered(true)
local results = bottom_aligned(false)
local corner = bottom_aligned(true)

local function outline()
	local columns, top, bottom = screen()
	if columns < 110 then
		return results()
	end
	local width = math.min(58, math.floor(columns * 0.35))
	return window("NE", width, fit(bottom - top, bottom - top - frame), top, columns - 1)
end

local layouts = {
	buffers = corner,
	history = corner,
	grep = results,
	grep_live = results,
	cli = results,
	buf_lines = results,
	diagnostic = results,
	lsp = results,
	list = results,
	git_commits = results,
	git_hunks = results,
	marks = results,
	registers = results,
	treesitter = outline,
	keymaps = wide_palette,
}

-- Giữ điểm neo ở cửa sổ gọi picker khi MiniPick tính lại layout sau resize.
local function compact(max_rows, wanted_width)
	local win = vim.api.nvim_get_current_win()
	local cursor = vim.api.nvim_win_get_cursor(win)
	return function()
		local columns, top, bottom = screen()
		local width = fit(wanted_width or 48, columns - frame)
		local height = fit(max_rows, bottom - top - frame)
		local col = math.max(0, math.floor((columns - width - frame) / 2))
		local row = top + math.max(0, math.floor((bottom - top - height - frame) / 2))
		local config = window("NW", width, height, row, col)
		local pos = vim.api.nvim_win_is_valid(win) and vim.fn.screenpos(win, cursor[1], cursor[2] + 1) or { row = 0, col = 0 }
		local above, below = pos.row - top - 1, bottom - pos.row
		if pos.row <= top or pos.row > bottom or math.max(above, below) <= frame then
			return config
		end

		local open_below = below >= height + frame or below >= above
		config.anchor = open_below and "NW" or "SW"
		config.height = fit(height, (open_below and below or above) - frame)
		config.col = math.max(0, math.min(pos.col - 1, columns - width - frame))
		config.row = open_below and pos.row or pos.row - 1
		return config
	end
end

function M.with_layout(name, opts, local_opts)
	local config = layouts[name] or palette
	if name == "spellsuggest" then
		config = compact(9)
	elseif name == "lsp" and local_opts and local_opts.scope == "document_symbol" then
		config = outline
	end
	return vim.tbl_deep_extend("force", { window = { config = config } }, opts or {})
end

function M.load()
	local first_load = not _G.MiniPick
	if first_load then
		require("mini.pick").setup({
			options = { use_cache = true },
			window = {
				config = palette,
				prompt_prefix = " › ",
				prompt_caret = "│",
			},
		})
		vim.ui.select = M.ui_select
	end
	if not _G.MiniExtra then
		require("mini.extra").setup()
	end
	if first_load then
		for name in pairs(layouts) do
			local picker = MiniPick.builtin[name] or MiniExtra.pickers[name]
			MiniPick.registry[name] = function(local_opts) return picker(local_opts, M.with_layout(name, nil, local_opts)) end
		end
		MiniPick.registry.spellsuggest = M.extra.spellsuggest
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
				return get()[k](local_opts, M.with_layout(k, opts, local_opts))
			end
		end,
	})
end

M.builtin = lazy(function() return MiniPick.builtin end)
M.extra = lazy(function() return MiniExtra.pickers end)

-- Grep live mặc định literal. <C-e> literal/regex, <C-o> thêm glob.
-- Items đổi theo query nên tắt cache match.
function M.grep_live(local_opts, opts)
	local_opts = vim.tbl_extend("force", { method = "plain" }, local_opts or {})
	opts = vim.tbl_deep_extend("force", { options = { use_cache = false } }, opts or {})
	return M.builtin.grep_live(local_opts, opts)
end

function M.ui_select(items, opts, on_choice)
	M.load()
	opts = opts or {}
	local width = math.max(36, vim.fn.strdisplaywidth(opts.prompt or opts.kind or "") + 4)
	local format = opts.format_item or tostring
	for _, item in ipairs(items) do
		width = math.max(width, vim.fn.strdisplaywidth(format(item)) + 2)
	end
	local start_opts = { window = { config = compact(math.min(#items, 9), math.min(width, 80)) } }
	return MiniPick.ui_select(items, opts, on_choice, start_opts)
end

return M
