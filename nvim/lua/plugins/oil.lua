-- oil: sửa thư mục như buffer (đổi tên / tạo / xoá bằng cách sửa dòng rồi :w), g? xem phím
-- Git status (oil-git-status): 2 ký tự ở sign column như `git status -s` (trái = index, phải = worktree)
-- Lazy: nạp khi bấm phím / gọi :Oil / mở thư mục (nvim <dir>, :e <dir>) / mở buffer oil:// (session)
local lazy = require("config.lazy")
local map = vim.keymap.set

local load = lazy.once(function()
	vim.pack.add({
		"https://github.com/stevearc/oil.nvim",
		"https://github.com/refractalize/oil-git-status.nvim",
	})

	require("oil").setup({
		default_file_explorer = true, -- nvim . / :e dir => oil
		columns = { "icon" }, -- mini.icons
		skip_confirm_for_simple_edits = true,
		delete_to_trash = true,
		watch_for_changes = true,
		win_options = { signcolumn = "yes:2" }, -- chỗ cho 2 cột git status
		keymaps = {
			["q"] = { "actions.close", mode = "n" },
			["<C-s>"] = false,
			["<C-h>"] = false, -- giữ <C-h>/<C-l> cho chuyển split / pane tmux
			["<C-l>"] = false,
			["<C-v>"] = { "actions.select", opts = { vertical = true } },
			["<C-x>"] = { "actions.select", opts = { horizontal = true } },
			["<C-r>"] = "actions.refresh",
		},
		view_options = {
			show_hidden = true,
			is_always_hidden = function(name) return name == ".." or name == ".git" end,
		},
		float = { border = "single", max_width = 0.8, max_height = 0.8, preview_split = "right" },
		confirmation = { border = "single" },
		progress = { border = "single" },
		keymaps_help = { border = "single" },
	})
	require("oil-git-status").setup({ show_ignored = true }) -- = mặc định (type của plugin bắt buộc truyền)
end)

local function oil()
	load()
	return require("oil")
end
map("n", "-", function() oil().open_float(nil, { preview = {} }) end, { desc = "Oil (file dir)" })
map("n", "<leader>e", function() oil().toggle_float() end, { desc = "Files (buffer dir)" })
map("n", "<leader>E", function() oil().toggle_float(vim.fn.getcwd()) end, { desc = "Files (cwd)" })
lazy.on_cmd({ "Oil" }, load)

-- Thư mục: oil chiếm buffer thư mục ở BufAdd (đổi tên thành oil://, nvim đọc tiếp qua BufReadCmd của oil).
-- `nvim <dir>` => nạp ngay lúc khởi động (như khi không lazy). Sau đó: buffer thư mục mới => nạp rồi chạy tay
-- autocmd BufAdd của oil (vừa tạo nên không tự chạy cho sự kiện đang diễn ra); buffer oil:// (session) => nạp rồi đọc
local arg = vim.fn.argv(0) --[[@as string]]
if vim.fn.argc() > 0 and vim.fn.isdirectory(arg) == 1 then
	load()
else
	local group = vim.api.nvim_create_augroup("user_oil_lazy", {})
	vim.api.nvim_create_autocmd("BufAdd", {
		group = group,
		nested = true,
		callback = function(ev)
			if ev.file ~= "" and vim.fn.isdirectory(ev.file) == 1 then
				vim.api.nvim_del_augroup_by_id(group)
				load()
				for _, au in ipairs(vim.api.nvim_get_autocmds({ group = "Oil", event = "BufAdd" })) do
					au.callback({ buf = ev.buf })
				end
			end
		end,
	})
	vim.api.nvim_create_autocmd("BufReadCmd", {
		group = group,
		pattern = "oil://*",
		nested = true,
		callback = function(ev)
			vim.api.nvim_del_augroup_by_id(group)
			oil().load_oil_buffer(ev.buf)
		end,
	})
end
