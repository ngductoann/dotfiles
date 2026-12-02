-- nvim-tree: sidebar file bên trái (thay snacks explorer). Icon qua mini.icons (mock nvim-web-devicons,
-- plugins/mini-icons.lua). Cấu hình + màu NvimTree* như NvChad (base46, glassy khi transparent).
--   <leader>e  mở + focus cây ở root (LSP root > .git > cwd), nhảy tới file đang mở
--   <C-n>      bật / tắt cây
-- Trong cây: g? xem mọi phím (a tạo, r đổi tên, d xoá, x/c/p cắt/chép/dán, H file ẩn, I file bị ignore, <C-v>/<C-x>
-- mở split). Mở thư mục (nvim ., :e dir) => cây (hijack_directories, netrw tắt ở init.lua).
-- Lazy: nạp ở lần đầu bấm phím / gõ :NvimTree*, hoặc khi vào buffer thư mục (autocmd cuối file).
local root = require("config.util").root

local function setup()
	-- Giao diện theo nvim-tree của NvChad (nvchad/configs/nvimtree.lua). Màu: integration nvimtree của base46,
	-- cache đã nạp ở plugins/nvchad.lua (khỏi dofile base46_cache .. "nvimtree").
	require("nvim-tree").setup({
		filters = { dotfiles = false, custom = { "^\\.git$" } },
		-- netrw đã tắt ở init.lua => không có augroup FileExplorer để gỡ: hijack_netrw chỉ để lại E216 trong v:errmsg
		-- (scripts/check.sh báo lỗi). disable_netrw giữ hijack_directories (:e dir => cây).
		disable_netrw = true,
		hijack_netrw = false,
		hijack_cursor = true,
		sync_root_with_cwd = true,
		update_focused_file = {
			enable = true,
			update_root = false,
		},
		view = {
			width = 30,
			preserve_window_proportions = true,
		},
		renderer = {
			root_folder_label = false,
			highlight_git = true,
			indent_markers = { enable = true },
			icons = {
				glyphs = {
					default = "󰈚",
					folder = {
						default = "",
						empty = "",
						empty_open = "",
						open = "",
						symlink = "",
					},
					git = { unmerged = "" },
				},
			},
		},
		help = { sort_by = "desc" }, -- g?: xếp theo mô tả, dễ tìm hơn theo phím
	})

	-- Đổi tên trong cây => LSP sửa import (snacks.rename, như <leader>cR). Theo docs snacks: nvim-tree có thể bắn
	-- NodeRenamed hai lần cho một lần đổi => bỏ event trùng (snippet gốc quên gán prev nên không lọc được).
	-- Subscribe ngay sau setup ở trên => không cần chờ User NvimTreeSetup.
	local api = require("nvim-tree.api")
	local prev = { new_name = "", old_name = "" }
	api.events.subscribe(api.events.Event.NodeRenamed, function(data)
		if prev.new_name ~= data.new_name or prev.old_name ~= data.old_name then
			prev = { new_name = data.new_name, old_name = data.old_name }
			Snacks.rename.on_rename_file(data.old_name, data.new_name)
		end
	end)
	return api
end

local tree = require("config.lazy").add({ "https://github.com/nvim-tree/nvim-tree.lua" }, {
	cmd = { "NvimTreeOpen", "NvimTreeToggle", "NvimTreeFocus", "NvimTreeFindFile", "NvimTreeFindFileToggle" },
	config = setup,
})

-- Thay hijack_directories lúc chưa nạp: vào buffer thư mục => nạp rồi bắn lại BufEnter cho riêng augroup NvimTree
-- (autocmd hijack của nvim-tree vừa tạo trong setup, lượt event hiện tại chưa tới nó)
vim.api.nvim_create_autocmd({ "BufEnter", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("user_nvim_tree_lazy", { clear = true }),
	nested = true,
	callback = function(ev)
		if vim.fn.isdirectory(vim.api.nvim_buf_get_name(ev.buf)) == 1 then
			tree()
			vim.api.nvim_exec_autocmds("BufEnter", { group = "NvimTree", buffer = ev.buf })
			return true
		end
	end,
})

local map = vim.keymap.set
map("n", "<leader>e", function()
	local file = vim.api.nvim_buf_get_name(0)
	tree().tree.open({ path = root(), find_file = vim.bo.buftype == "" and file ~= "" })
end, { desc = "Explorer (root)" })
map("n", "<C-n>", function() tree().tree.toggle({ path = root(), find_file = true, focus = true }) end, { desc = "Toggle explorer" })
