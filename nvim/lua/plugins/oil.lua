-- oil.nvim: file explorer, sửa thư mục như một buffer (đổi tên / tạo / xoá / chuyển file bằng cách sửa dòng rồi :w).
-- Mở thư mục (nvim ., :e dir) => oil (default_file_explorer, netrw tắt ở init.lua).
--   -          mở oil float ở thư mục file đang mở (con trỏ trên file đó)
--   <leader>e  oil float ở root (LSP root > .git > cwd)
-- Float luôn mở kèm preview bên phải (tự cập nhật khi di con trỏ, <C-p> tắt / bật lại).
--   <leader>E  oil ở cửa sổ hiện tại (không float), thư mục file đang mở
-- Trong oil: g? xem mọi phím. <CR> mở, - lên thư mục cha, _ về cwd, g. file ẩn, gd bật cột chi tiết, <C-p> preview,
-- <C-v>/<C-x> mở split, q / <Esc> đóng.
--   <C-h> / <C-l>  (trong float) lên thư mục cha / vào thư mục, mở file. Oil ở cửa sổ thường: chuyển split như cũ
--   gy / gY   chép đường dẫn tuyệt đối / tương đối (với cwd) của mục dưới con trỏ
--   gf / g/   tìm file / grep trong thư mục đang xem (snacks picker)
--   gT        mở terminal ở thư mục đang xem (snacks terminal)
-- Giao diện = telescope borderless của NvChad (như snacks picker): khối darker_black, viền "solid" cùng nền, tiêu đề
-- chip đỏ, dòng chọn black2; preview tiêu đề chip xanh. Màu Oil* ở hl_add của lua/chadrc.lua (base46 không có
-- integration oil), tên file theo loại = UserFile* như yazi (util.file_kind_hl).
-- Đổi tên file => oil tự báo LSP sửa import (lsp_file_methods, mặc định bật).
-- Lazy: nạp ở lần đầu bấm phím / gõ :Oil, hoặc khi vào buffer thư mục (autocmd cuối file).
local util = require("config.util")

local float_hl = table.concat({
	"Normal:OilNormal",
	"NormalFloat:OilNormal",
	"FloatBorder:OilBorder",
	"FloatTitle:OilTitle",
	"CursorLine:OilCursorLine",
	"EndOfBuffer:OilBorder",
}, ",")

local detail = false

-- Đường dẫn mục dưới con trỏ (không có mục, vd thư mục rỗng => chính thư mục đang xem)
local function entry_path()
	local oil = require("oil")
	local dir, entry = oil.get_current_dir(), oil.get_cursor_entry()
	if not dir then
		return nil
	end
	return entry and vim.fs.joinpath(dir, entry.name) or dir
end

local function yank(relative)
	return function()
		local path = entry_path()
		if not path then
			return
		end
		if relative then
			path = vim.fs.relpath(vim.uv.cwd() or "", path) or vim.fn.fnamemodify(path, ":~")
		end
		vim.fn.setreg("+", path)
		vim.notify("Đã chép: " .. path)
	end
end

-- <C-h>/<C-l>: trong float = thư mục cha / mở; oil ở cửa sổ thường (<leader>E, nvim .) => vẫn là tmux-navigator
-- (chuyển split / pane tmux, plugins/tmux-navigator.lua)
local function float_or(action, nav)
	return function()
		if vim.api.nvim_win_get_config(0).relative ~= "" then
			require("oil.actions")[action].callback()
		else
			vim.cmd(nav)
		end
	end
end

-- Đóng oil rồi chạy fn(dir) với thư mục đang xem (picker / terminal không mở chồng lên float)
local function in_dir(fn)
	return function()
		local oil = require("oil")
		local dir = oil.get_current_dir()
		if not dir then
			return
		end
		oil.close()
		fn(dir)
	end
end

local function setup()
	local oil = require("oil")
	oil.setup({
		default_file_explorer = true,
		columns = { "icon" },
		skip_confirm_for_simple_edits = true,
		delete_to_trash = true, -- thùng rác freedesktop (~/.local/share/Trash), g\ xem / khôi phục
		watch_for_changes = true,
		win_options = { cursorline = true },
		keymaps = {
			["<C-h>"] = { desc = "Parent dir (float)", callback = float_or("parent", "TmuxNavigateLeft"), mode = "n" },
			["<C-l>"] = { desc = "Open (float)", callback = float_or("select", "TmuxNavigateRight"), mode = "n" },
			["<C-s>"] = false,
			["<C-v>"] = { "actions.select", opts = { vertical = true } },
			["<C-x>"] = { "actions.select", opts = { horizontal = true } },
			["<C-r>"] = "actions.refresh",
			["q"] = { "actions.close", mode = "n" },
			["<Esc>"] = { "actions.close", mode = "n" },
			["gd"] = {
				desc = "Toggle file detail view",
				callback = function()
					detail = not detail
					oil.set_columns(detail and { "icon", "permissions", "size", "mtime" } or { "icon" })
				end,
			},
			["gy"] = { desc = "Yank absolute path", callback = yank(false) },
			["gY"] = { desc = "Yank relative path", callback = yank(true) },
			["gf"] = { desc = "Find files in dir", callback = in_dir(function(dir) Snacks.picker.files({ cwd = dir }) end) },
			["g/"] = { desc = "Grep in dir", callback = in_dir(function(dir) Snacks.picker.grep({ cwd = dir }) end) },
			["gT"] = { desc = "Terminal in dir", callback = in_dir(function(dir) Snacks.terminal(nil, { cwd = dir }) end) },
		},
		view_options = {
			show_hidden = true,
			is_always_hidden = function(name) return name == ".." or name == ".git" end,
			highlight_filename = function(entry, is_hidden)
				if entry.type == "file" and not is_hidden then
					return util.file_kind_hl(entry.name)
				end
			end,
		},
		float = {
			padding = 2,
			max_width = 0.8, -- chia đôi với preview
			max_height = 0.7,
			preview_split = "right",
			border = util.BORDER,
			win_options = { winblend = 0, winhighlight = float_hl },
			-- Tiêu đề chip: thêm khoảng trắng hai bên, đường dẫn rút gọn ~
			get_win_title = function(winid)
				local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(winid))
				local path = name:match("^oil://(.*)$")
				return " " .. (path and vim.fn.fnamemodify(path, ":~") or name) .. " "
			end,
		},
		preview_win = {
			win_options = { winhighlight = float_hl .. ",FloatTitle:OilPreviewTitle" },
		},
		confirmation = { border = util.BORDER, win_options = { winblend = 0, winhighlight = float_hl } },
		progress = { border = util.BORDER, win_options = { winblend = 0, winhighlight = float_hl } },
		keymaps_help = { border = util.BORDER },
		ssh = { border = util.BORDER },
	})
	return oil
end

local oil = require("config.lazy").add({ "https://github.com/stevearc/oil.nvim" }, {
	cmd = "Oil",
	config = setup,
})

-- Hijack thư mục lúc oil chưa nạp: vào buffer thư mục => nạp (setup đăng ký hijack cho các lần sau) rồi mở oil ở
-- chính cửa sổ đó, xoá buffer thư mục cũ
vim.api.nvim_create_autocmd({ "BufEnter", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("user_oil_lazy", { clear = true }),
	nested = true,
	callback = function(ev)
		local dir = vim.api.nvim_buf_get_name(ev.buf)
		if vim.fn.isdirectory(dir) == 1 then
			oil().open(dir)
			if vim.api.nvim_buf_is_valid(ev.buf) and ev.buf ~= vim.api.nvim_get_current_buf() then
				pcall(vim.api.nvim_buf_delete, ev.buf, { force = true })
			end
			return true
		end
	end,
})

local map = vim.keymap.set
map("n", "-", function() oil().open_float(nil, { preview = {} }) end, { desc = "Oil (file dir)" })
map("n", "<leader>e", function() oil().open_float(util.root(), { preview = {} }) end, { desc = "Explorer (root)" })
map("n", "<leader>E", function() oil().open() end, { desc = "Explorer (file dir, window)" })
