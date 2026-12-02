-- Picker = snacks.picker (plugins/snacks.lua setup, phím ở plugins/snacks-picker.lua). File này: layout theo loại
-- picker, M.opts truyền cho Snacks.setup và vài picker tự dựng. Không chạm `Snacks` ở top-level (require trước setup).
--
-- Giao diện = telescope "borderless" của NvChad (màu: integration "snacks" của base46, ui.telescope.style ở chadrc):
--   ┌ chip đỏ: tên picker ┐┌──── chip xanh: file ────┐
--   │    ô nhập   (black2) ││                         │
--   ├─────────────────────┤│                         │
--   │ danh sách           ││ preview                 │
--   │ (darker_black)      ││ (darker_black)          │
--   └─────────────────────┘└─────────────────────────┘
-- Mỗi khối là một float viền "solid" (đệm cùng nền, không vạch nét), tiêu đề giữa cạnh trên như telescope.
--
-- Layout:
--   chad        giữa màn hình 87% x 80%, preview bên phải 55% (như layout_config telescope của NvChad);
--               màn hình hẹp => chad_stack (preview xếp dưới danh sách)
--   chad_drop   dropdown không preview, hẹp, lệch lên trên: lịch sử lệnh / tìm kiếm, icons, chọn nhanh
--   chad_side   cột phải cao hết màn hình, preview là chính cửa sổ code: symbols, treesitter, lines
--   M.cursor()  dropdown nhỏ cạnh con trỏ (dưới nếu đủ chỗ, không thì trên): vim.ui.select, spell suggest
local M = {}
local util = require("config.util")
local frame = 2 -- số hàng/cột viền của một khối, gồm cả hai cạnh
local PROMPT = 1 + frame -- khối ô nhập: 1 dòng + đệm trên/dưới

-- Chừa chỗ cho tabline, statusline và command line.
local function screen()
	local top, bottom = util.editor_rows()
	return vim.o.columns, top, bottom
end

local function fit(wanted, space) return math.max(1, math.min(wanted, space)) end

-- Kích thước / vị trí của khối gốc tính lại mỗi lần snacks dựng layout (mở picker, resize)
local function place(box, geo)
	for _, key in ipairs({ "width", "height", "row", "col" }) do
		box[key] = function() return geo()[key] end
	end
	return box
end

-- Cột picker: khối ô nhập (chip tiêu đề đỏ) chồng trên khối danh sách
local function column(title)
	return {
		box = "vertical",
		{ win = "input", height = 1, border = true, title = title or "{title} {live} {flags}", title_pos = "center" },
		{ win = "list", border = true },
	}
end

-- opts.stack: preview xếp dưới thay vì bên phải · opts.preview_size: rộng (hoặc cao khi stack) của preview
-- Gốc không viền (chỉ để đặt vị trí); preview luôn có trong layout (ẩn bằng hidden) để <a-p> bật được.
local function build(geo, opts)
	opts = opts or {}
	local size = opts.preview_size or 0.55
	return {
		hidden = opts.hidden,
		preview = opts.preview,
		layout = place({
			box = opts.stack and "vertical" or "horizontal",
			backdrop = false,
			border = "none",
			column(opts.title),
			{
				win = "preview",
				title = "{preview}",
				title_pos = "center",
				border = true,
				width = not opts.stack and size or nil,
				height = opts.stack and size or nil,
			},
		}, geo),
	}
end

local function centered(width, height)
	local columns, top, bottom = screen()
	local rows = bottom - top
	local w, h = fit(width, columns - 2), fit(height, rows)
	return {
		width = w,
		height = h,
		col = math.max(0, math.floor((columns - w) / 2)),
		row = top + math.max(0, math.floor((rows - h) / 2)),
	}
end

local function main_geo()
	local columns, top, bottom = screen()
	return centered(math.floor(columns * 0.87), math.floor((bottom - top) * 0.8))
end

-- Dropdown: tối đa 15 dòng danh sách, đặt ở 1/4 trên như dropdown của telescope
local function drop_geo()
	local columns, top, bottom = screen()
	local rows = bottom - top
	local geo = centered(math.min(math.max(60, math.floor(columns * 0.5)), 90), PROMPT + frame + math.min(15, rows))
	geo.row = top + math.max(0, math.floor((rows - geo.height) / 4))
	return geo
end

local function side_geo()
	local columns, top, bottom = screen()
	local w = math.min(58, math.floor(columns * 0.35))
	return { width = w, height = bottom - top, col = columns - w, row = top }
end

M.layouts = {
	chad = build(main_geo),
	chad_stack = build(main_geo, { stack = true, preview_size = 0.5 }),
	chad_drop = build(drop_geo, { hidden = { "preview" } }),
	-- preview = "main": di chuyển trong danh sách là thấy vị trí ngay ở cửa sổ code
	chad_side = build(side_geo, { preview = "main" }),
}

-- Màn hình hẹp: preview không đủ chỗ bên phải => xếp dưới (như layout "flex" của telescope)
local function main() return vim.o.columns < 120 and "chad_stack" or "chad" end
-- Cột phải cần chỗ cho code bên trái
local function side() return vim.o.columns < 110 and main() or "chad_side" end

-- Dropdown cạnh con trỏ của cửa sổ đang đứng lúc gọi (chụp ngay: lúc snacks tính lại layout, cửa sổ hiện tại là picker).
-- rows/width = kích thước danh sách mong muốn. Không thấy con trỏ / không đủ chỗ => giữa màn hình.
function M.cursor(rows, width)
	local win = vim.api.nvim_get_current_win()
	local cursor = vim.api.nvim_win_get_cursor(win)
	local function geo()
		local columns, top, bottom = screen()
		local config = centered((width or 48) + frame, rows + PROMPT + frame)
		local pos = vim.api.nvim_win_is_valid(win) and vim.fn.screenpos(win, cursor[1], cursor[2] + 1) or { row = 0, col = 0 }
		local above, below = pos.row - top - 1, bottom - pos.row
		if pos.row <= top or pos.row > bottom or math.max(above, below) <= PROMPT + frame then
			return config
		end
		local open_below = below >= config.height or below >= above
		config.height = math.min(config.height, open_below and below or above)
		config.col = math.max(0, math.min(pos.col - 1, columns - config.width))
		config.row = open_below and pos.row or pos.row - 1 - config.height
		return config
	end
	return build(geo, { hidden = { "preview" }, title = "{title}" })
end

-- Layout theo source; mặc định (M.opts.layout) là main(). Đè cả layout riêng của snacks (vscode, ivy, select...)
local source_layout = {
	command_history = "chad_drop",
	search_history = "chad_drop",
	icons = "chad_drop",
	gh_actions = "chad_drop",
	gh_labels = "chad_drop",
	gh_reactions = "chad_drop",
	colorschemes = main,
	lsp_symbols = side,
	treesitter = side,
	lines = side,
	spelling = function() return M.cursor(9) end,
}

-- Nhảy LSP (gd, grr, gri, gy) ở cửa sổ hiện tại như vim.lsp.buf.*, không chuyển sang split đang hiện file đích
local lsp_jump = { jump = { reuse_win = false } }

local sources = {
	-- Grep mặc định literal; <a-r> bật regex, lọc file: gõ "từ khoá -- -g *.lua"
	grep = { regex = false },
	-- Gõ tên file: điểm khớp ngang nhau => file mở nhiều / gần đây lên trước (frecency, ghi ở BufWinEnter)
	files = { matcher = { frecency = true } },
	git_files = { matcher = { frecency = true } },
}
for name, layout in pairs(source_layout) do
	sources[name] = sources[name] or {}
	sources[name].layout = layout
end
for _, name in ipairs({ "lsp_definitions", "lsp_declarations", "lsp_implementations", "lsp_references", "lsp_type_definitions" }) do
	sources[name] = vim.tbl_extend("force", sources[name] or {}, lsp_jump)
end

-- Icon kind / diagnostic dùng chung với blink, diagnostic (config/util.lua); snacks cần dấu cách sau icon.
-- Kind snacks có mà lspkind của NvChad không có (Unknown, Control...) giữ icon mặc định của snacks.
local kinds = {}
for kind, icon in pairs(util.kind_icons()) do
	kinds[kind] = icon .. " "
end
local diagnostics = {}
for i, name in ipairs(util.SEV_HL) do
	diagnostics[name] = util.SEV_ICON[i] .. " "
end

M.opts = {
	prompt = "   ", -- prompt_prefix telescope của NvChad
	layout = { preset = main, cycle = true },
	layouts = M.layouts,
	sources = sources,
	-- vim.ui.select tự gán ở plugins/snacks-picker.lua (M.ui_select: popup cạnh con trỏ, rộng theo nội dung)
	ui_select = false,
	icons = { kinds = kinds, diagnostics = diagnostics },
	-- Frecency lưu ở SQLite (nhiều nvim cùng lúc, vd mỗi pane tmux, không ghi đè nhau như file .dat). Debian chỉ có
	-- libsqlite3.so.0 (bản .so trần nằm ở gói -dev) => nạp theo soname; không có thì snacks lùi về file .dat
	db = { sqlite3_path = jit.os == "Linux" and "libsqlite3.so.0" or nil },
	win = {
		-- <Esc> đóng luôn (không qua normal mode của ô nhập)
		input = { keys = { ["<Esc>"] = { "close", mode = { "n", "i" } } } },
	},
}

function M.ui_select(items, opts, on_choice)
	opts = opts or {}
	local width = math.max(36, vim.fn.strdisplaywidth(opts.prompt or opts.kind or "") + 4)
	local format = opts.format_item or tostring
	for i, item in ipairs(items) do
		width = math.max(width, vim.fn.strdisplaywidth(i .. " " .. format(item)) + 2)
	end
	local layout = M.cursor(math.min(#items, 9), math.min(width, 80))
	opts = vim.tbl_extend("force", opts, {
		snacks = vim.tbl_deep_extend("force", opts.snacks or {}, { layout = layout }),
	})
	return Snacks.picker.select(items, opts, on_choice)
end

-- Option của nvim (mini.extra có, snacks không): chọn => ":set tên=giá trị" chờ sửa ở cmdline
function M.options()
	local items = {}
	for name, info in pairs(vim.api.nvim_get_all_options_info()) do
		local ok, value = pcall(vim.api.nvim_get_option_value, name, {})
		value = ok and value or info.default
		items[#items + 1] = {
			text = name,
			name = name,
			value = value,
			info = info,
			preview = {
				text = ("%s (%s, %s)\n\nhiện tại: %s\nmặc định: %s"):format(
					name,
					info.scope,
					info.type,
					vim.inspect(value),
					vim.inspect(info.default)
				),
			},
		}
	end
	table.sort(items, function(a, b) return a.name < b.name end)
	return Snacks.picker.pick({
		title = "Options",
		items = items,
		preview = "preview",
		format = function(item)
			local value = vim.inspect(item.value)
			return {
				{ ("%-24s"):format(item.name), "SnacksPickerLabel" },
				{ " " },
				{ value, item.value == item.info.default and "SnacksPickerComment" or "SnacksPickerSpecial" },
			}
		end,
		confirm = function(picker, item)
			picker:close()
			if not item then
				return
			end
			local cmd = item.info.type == "boolean" and ("set %s%s"):format(item.value and "no" or "", item.name)
				or ("set %s=%s"):format(item.name, (tostring(item.value):gsub('([ \\|"])', "\\%1")))
			vim.schedule(function() vim.api.nvim_feedkeys(":" .. cmd, "n", false) end)
		end,
	})
end

return M
