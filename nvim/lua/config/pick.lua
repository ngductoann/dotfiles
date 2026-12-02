-- Picker = snacks.picker (plugins/snacks.lua setup, phím ở plugins/snacks-picker.lua). File này: layout theo loại
-- picker, M.opts truyền cho Snacks.setup và vài picker tự dựng. Không chạm `Snacks` ở top-level (require trước setup).
--
-- Layout (mọi khối là float "solid" của config: dải đệm cùng nền, không vạch nét, tiêu đề trên viền):
--   palette       giữa màn hình, lệch lên trên: files, recent, help, commands... (preview ẩn, <a-p> bật)
--   wide_palette  như palette nhưng rộng: keymaps
--   results       dải dưới cùng rộng hết màn hình + preview bên phải: grep, lsp, diagnostics, list, git log/diff...
--   results_low   như results nhưng thấp (10 dòng): grep, todo
--   corner        góc trái dưới, nhỏ: buffers, lịch sử lệnh / tìm kiếm
--   outline       cột phải cao hết màn hình, preview ngay ở cửa sổ code: symbols, treesitter (màn hình hẹp => results)
--   M.cursor()    popup cạnh con trỏ (dưới nếu đủ chỗ, không thì trên): vim.ui.select, spell suggest
local M = {}
local util = require("config.util")
local frame = 2 -- số hàng/cột viền của một khối, gồm cả hai cạnh

-- Ô nhập cách danh sách một dòng trống (đệm, không vạch "─" như mặc định của snacks)
local GAP = { "", "", "", "", "", " ", "", "" }

-- Chừa chỗ cho tabline, statusline và command line.
local function screen()
	local top, bottom = util.editor_rows()
	return vim.o.columns, top, bottom
end

local function fit(wanted, space) return math.max(1, math.min(wanted, space)) end

-- Kích thước / vị trí của khối ngoài cùng (gồm viền) tính lại mỗi lần snacks dựng layout (mở picker, resize)
local function place(box, geo)
	for _, key in ipairs({ "width", "height", "row", "col" }) do
		box[key] = function() return geo()[key] end
	end
	return box
end

-- Khung chung: [ô nhập + danh sách] (tiêu đề = tên picker + cờ) | preview (tiêu đề = file đang xem).
-- Gốc không viền (chỉ để đặt vị trí), mỗi khối con có viền "solid" riêng => hai khối đặc cạnh nhau.
local function frame_layout(geo, opts)
	opts = opts or {}
	return {
		hidden = opts.hidden,
		preview = opts.preview,
		layout = place({
			box = "horizontal",
			backdrop = false,
			border = "none",
			{
				box = "vertical",
				border = true, -- = 'winborder' ("solid", config/options.lua)
				title = "{title} {live} {flags}",
				title_pos = "left",
				{ win = "input", height = 1, border = GAP },
				{ win = "list", border = "none" },
			},
			{ win = "preview", title = "{preview}", border = true, width = opts.preview_width or 0.5 },
		}, geo),
	}
end

-- rows = số dòng danh sách; khối ngoài = rows + ô nhập + dòng đệm + viền
local function outer(width, rows) return width + frame, rows + 2 + frame end

local function centered(wide)
	return function()
		local columns, top, bottom = screen()
		local rows = bottom - top
		local width = wide and math.min(math.max(80, math.floor(columns * 0.88)), 136)
			or math.min(math.max(64, math.floor(columns * 0.68)), 96)
		local w, h = outer(fit(width, columns - frame - 2), fit(math.min(20, math.floor(rows * 0.52)), rows - frame - 2))
		return {
			width = w,
			height = h,
			col = math.max(0, math.floor((columns - w) / 2)),
			row = top + math.max(0, math.floor((rows - h) / 3)),
		}
	end
end

-- Sát statusline, cách mép trái 1 cột. corner: hẹp và thấp hơn; max_rows: số dòng danh sách tối đa (mặc định 20/15)
local function bottom_aligned(corner, max_rows)
	max_rows = max_rows or (corner and 15 or 20)
	return function()
		local columns, top, bottom = screen()
		local rows = bottom - top
		local width = corner and math.min(80, math.max(52, math.floor(columns * 0.55))) or columns
		local w, h = outer(fit(width, columns - frame - 2), fit(math.min(max_rows, math.floor(rows * 0.45)), rows - frame - 2))
		return { width = w, height = h, col = 1, row = bottom - h }
	end
end

local function right_column()
	local columns, top, bottom = screen()
	local w, h = outer(math.min(58, math.floor(columns * 0.35)), bottom - top - frame - 2)
	return { width = w, height = h, col = columns - 1 - w, row = top }
end

M.layouts = {
	palette = frame_layout(centered(false), { hidden = { "preview" } }),
	wide_palette = frame_layout(centered(true), { hidden = { "preview" } }),
	results = frame_layout(bottom_aligned(false)),
	results_low = frame_layout(bottom_aligned(false, 10)), -- như results nhưng thấp: grep, todo
	corner = frame_layout(bottom_aligned(true), { hidden = { "preview" } }),
	-- preview = "main": di chuyển trong danh sách là thấy vị trí ngay ở cửa sổ code
	outline = frame_layout(right_column, { preview = "main" }),
}

-- Cột phải cần chỗ cho code bên trái
local function outline() return vim.o.columns < 110 and "results" or "outline" end

-- Popup cạnh con trỏ của cửa sổ đang đứng lúc gọi (chụp ngay: lúc snacks tính lại layout, cửa sổ hiện tại là picker).
-- rows/width = kích thước danh sách mong muốn. Không thấy con trỏ / không đủ chỗ => giữa màn hình.
function M.cursor(rows, width)
	local win = vim.api.nvim_get_current_win()
	local cursor = vim.api.nvim_win_get_cursor(win)
	local function geo()
		local columns, top, bottom = screen()
		local w, h = outer(fit(width or 48, columns - frame), fit(rows, bottom - top - frame - 2))
		local config = {
			width = w,
			height = h,
			col = math.max(0, math.floor((columns - w) / 2)),
			row = top + math.max(0, math.floor((bottom - top - h) / 2)),
		}
		local pos = vim.api.nvim_win_is_valid(win) and vim.fn.screenpos(win, cursor[1], cursor[2] + 1) or { row = 0, col = 0 }
		local above, below = pos.row - top - 1, bottom - pos.row
		if pos.row <= top or pos.row > bottom or math.max(above, below) <= frame + 2 then
			return config
		end
		local open_below = below >= h or below >= above
		config.height = math.min(h, open_below and below or above)
		config.col = math.max(0, math.min(pos.col - 1, columns - w))
		config.row = open_below and pos.row or pos.row - 1 - config.height
		return config
	end
	local layout = frame_layout(geo, { hidden = { "preview" } })
	layout.layout[1].title = "{title}"
	return layout
end

-- Layout theo source (đè cả layout riêng của snacks: vscode, ivy, select...)
local source_layout = {
	buffers = "corner",
	command_history = "corner",
	search_history = "corner",
	grep = "results_low",
	grep_word = "results_low",
	grep_buffers = "results_low",
	diagnostics = "results",
	diagnostics_buffer = "results",
	todo_comments = "results_low",
	lsp_definitions = "results",
	lsp_declarations = "results",
	lsp_implementations = "results",
	lsp_references = "results",
	lsp_type_definitions = "results",
	lsp_workspace_symbols = "results",
	jumps = "results",
	qflist = "results",
	loclist = "results",
	marks = "results",
	registers = "results",
	git_log = "results",
	git_log_file = "results",
	git_diff = "results",
	git_status = "results",
	git_stash = "results",
	gh_issue = "results",
	gh_pr = "results",
	undo = "results",
	autocmds = "results",
	notifications = "results",
	keymaps = "wide_palette",
	lsp_symbols = outline,
	treesitter = outline,
	spelling = function() return M.cursor(9) end,
}

-- Nhảy LSP (gd, grr, gri, gy) ở cửa sổ hiện tại như vim.lsp.buf.*, không chuyển sang split đang hiện file đích
local lsp_jump = { jump = { reuse_win = false } }

local sources = {
	-- Grep mặc định literal; <a-r> bật regex, lọc file: gõ "từ khoá -- -g *.lua"
	grep = { regex = false },
	-- Dòng của buffer: preview là chính cửa sổ code (như layout gốc của snacks)
	lines = { layout = { preset = "results", preview = "main" } },
	-- Gõ tên file: điểm khớp ngang nhau => file mở nhiều / gần đây lên trước (frecency, ghi ở BufWinEnter)
	files = { matcher = { frecency = true } },
	git_files = { matcher = { frecency = true } },
	-- Explorer: nền / viền / tiêu đề qua SnacksExplorer* (lua/theme/highlights.lua) thay vì nền float chung của picker
	--   => transparent thì trong suốt như editor. Snacks áp lại 'winhighlight' từ opts mỗi lần layout cập nhật (resize,
	--   vẽ lại; cửa sổ con dựng lại opts từ layout.win_opts) => sửa cả hai nguồn đó, gán thẳng vim.wo sẽ bị đè.
	explorer = {
		on_show = function(picker)
			local groups = {
				Normal = "SnacksExplorer",
				NormalNC = "SnacksExplorer",
				NormalFloat = "SnacksExplorer",
				FloatBorder = "SnacksExplorerBorder",
				FloatTitle = "SnacksExplorerTitle",
			}
			local function patch(opts)
				opts.wo = opts.wo or {}
				opts.wo.winhighlight = Snacks.util.winhl(opts.wo.winhighlight or {}, groups)
			end
			local layout = picker.layout
			for _, opts in pairs(layout.win_opts or {}) do
				patch(opts)
			end
			local wins = { layout.root }
			vim.list_extend(wins, vim.tbl_values(layout.wins or {}))
			vim.list_extend(wins, vim.tbl_values(layout.box_wins or {}))
			for _, win in ipairs(wins) do
				patch(win.opts)
				if win:valid() then
					Snacks.util.wo(win.win, { winhighlight = win.opts.wo.winhighlight })
				end
			end
		end,
	},
}
for name, layout in pairs(source_layout) do
	sources[name] = sources[name] or {}
	sources[name].layout = layout
end
for _, name in ipairs({ "lsp_definitions", "lsp_declarations", "lsp_implementations", "lsp_references", "lsp_type_definitions" }) do
	sources[name] = vim.tbl_extend("force", sources[name] or {}, lsp_jump)
end

-- Icon kind / diagnostic dùng chung với blink, diagnostic (config/util.lua); snacks cần dấu cách sau icon.
-- Kind snacks có mà KIND_ICONS không có (Unknown, Control...) giữ icon mặc định của snacks.
local kinds = {}
for kind, icon in pairs(util.KIND_ICONS) do
	kinds[kind] = icon .. " "
end
local diagnostics = {}
for i, name in ipairs(util.SEV_HL) do
	diagnostics[name] = util.SEV_ICON[i] .. " "
end

M.opts = {
	prompt = "› ",
	layout = { preset = "palette", cycle = true },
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
