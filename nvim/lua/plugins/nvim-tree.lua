-- nvim-tree: sidebar file bên trái (thay snacks explorer). Icon qua mini.icons (mock nvim-web-devicons,
-- plugins/mini-icons.lua). Màu NvimTree* của base46 (glassy khi transparent).
--   <leader>e  mở + focus cây ở root (LSP root > .git > cwd), nhảy tới file đang mở
--   <C-n>      bật / tắt cây
-- Trong cây: g? xem mọi phím (a tạo, r đổi tên, d xoá, x/c/p cắt/chép/dán, H file ẩn, I file bị ignore, <C-v>/<C-x>
-- mở split). Mở thư mục (nvim ., :e dir) => cây (hijack_directories, netrw tắt ở init.lua).
vim.pack.add({ "https://github.com/nvim-tree/nvim-tree.lua" })

local util = require("config.util")
local root, I, SEV = util.root, util.ICONS, util.SEV_ICON

-- Giao diện theo phần còn lại của config:
--   không signcolumn: git / diagnostic / ● đã sửa canh phải (glyph codicons như statusline, winbar)
--   vạch indent "│" như snacks indent, mũi tên thư mục = icon fold (options.lua), icon thư mục = mini.icons (󰉋)
--   dòng đầu: tên project (như dashboard), đường dẫn đầy đủ ở statusline
require("nvim-tree").setup({
	-- netrw đã tắt ở init.lua => không có augroup FileExplorer để gỡ: hijack_netrw chỉ để lại E216 trong v:errmsg
	-- (scripts/check.sh báo lỗi). disable_netrw giữ hijack_directories (:e dir => cây).
	disable_netrw = true,
	hijack_netrw = false,
	hijack_cursor = true, -- con trỏ đứng ở tên file, không ở icon
	sync_root_with_cwd = true,
	view = {
		width = { min = 30, max = 40, padding = 1 }, -- vừa tên dài nhất, trong khoảng 30–40 cột
		signcolumn = "no",
		cursorlineopt = "line",
	},
	renderer = {
		group_empty = true, -- a/b/c gộp một dòng khi thư mục chỉ có một thư mục con
		root_folder_label = function(path) return util.ICONS.explorer .. " " .. vim.fn.fnamemodify(path, ":t") end,
		highlight_git = "name",
		highlight_opened_files = "name",
		highlight_modified = "name",
		special_files = {}, -- README/Makefile không gạch chân
		indent_width = 2,
		indent_markers = {
			enable = true,
			inline_arrows = true,
			icons = { corner = "└", edge = "│", item = "│", bottom = " ", none = " " },
		},
		icons = {
			git_placement = "right_align",
			diagnostics_placement = "right_align",
			modified_placement = "right_align",
			bookmarks_placement = "after",
			padding = { icon = " ", folder_arrow = " " },
			symlink_arrow = " 󰁔 ",
			glyphs = {
				modified = I.modified,
				folder = {
					arrow_closed = "\u{f054}", -- như foldclose (options.lua)
					arrow_open = "\u{f078}", -- như foldopen
					default = "󰉋",
					open = "󰝰",
					empty = "󰉖",
					empty_open = "󰷏",
					symlink = "󰉒",
					symlink_open = "󰉒",
				},
				-- Codicons như statusline (util.ICONS)
				git = {
					unstaged = I.changed,
					staged = "\u{eab2}", -- nf-cod-check
					unmerged = "\u{e727}", -- nf-dev-git_merge
					renamed = "\u{eae0}", -- nf-cod-diff_renamed
					untracked = I.added,
					deleted = I.removed,
					ignored = "\u{eadd}", -- nf-cod-diff_ignored
				},
			},
		},
	},
	update_focused_file = { enable = true }, -- đổi buffer => cây nhảy theo
	diagnostics = {
		enable = true,
		show_on_dirs = true,
		severity = { min = vim.diagnostic.severity.WARN }, -- như virtual text: hint/info chỉ ở gutter của file
		icons = { error = SEV[1], warning = SEV[2], info = SEV[3], hint = SEV[4] },
	},
	modified = { enable = true, show_on_dirs = false },
	filters = { custom = { "^\\.git$" } },
	actions = { open_file = { window_picker = { enable = true } } },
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

local map = vim.keymap.set
map("n", "<leader>e", function()
	local file = vim.api.nvim_buf_get_name(0)
	api.tree.open({ path = root(), find_file = vim.bo.buftype == "" and file ~= "" })
end, { desc = "Explorer (root)" })
map("n", "<C-n>", function() api.tree.toggle({ path = root(), find_file = true, focus = true }) end, { desc = "Toggle explorer" })
