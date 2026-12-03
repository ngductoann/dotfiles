-- Git: dấu ở statuscolumn (config/statuscolumn.lua), nhánh + diff ở statusline, thao tác hunk <leader>gh*
-- Lazy: nạp sau lần vẽ màn hình đầu; setup tự gắn vào các buffer đã mở.
local map = vim.keymap.set

require("config.lazy").later(function()
	-- packadd! (chỉ thêm vào runtimepath, không chạy plugin/): plugin/gitsigns.lua gọi setup() với cấu hình mặc định,
	-- gắn buffer trước khi kịp setup với cấu hình bên dưới
	vim.pack.add({
		"https://github.com/lewis6991/gitsigns.nvim",
	}, {
		load = function(p) vim.cmd.packadd({ p.spec.name, bang = true }) end,
	})

	-- Mọi loại dấu đều là vạch thẳng mỏng (1/8 ô), phân biệt bằng màu (GitSigns* trong theme/init.lua)
	local bar = { text = "▏" }
	local git_signs = { add = bar, change = bar, delete = bar, topdelete = bar, changedelete = bar, untracked = bar }
	require("gitsigns").setup({
		signs = git_signs,
		signs_staged = git_signs,
		on_attach = function(buf)
			local gs = require("gitsigns")
			local function m(mode, l, r, desc) map(mode, l, r, { buffer = buf, desc = desc }) end
			m("n", "]h", function() gs.nav_hunk("next") end, "Next hunk")
			m("n", "[h", function() gs.nav_hunk("prev") end, "Prev hunk")
			m({ "n", "x" }, "<leader>ghs", ":Gitsigns stage_hunk<cr>", "Stage hunk")
			m({ "n", "x" }, "<leader>ghr", ":Gitsigns reset_hunk<cr>", "Reset hunk")
			m("n", "<leader>ghp", gs.preview_hunk_inline, "Preview hunk")
			m("n", "<leader>ghb", function() gs.blame_line({ full = true }) end, "Blame line")
			m("n", "<leader>ghd", gs.diffthis, "Diff this")
			m({ "o", "x" }, "ih", gs.select_hunk, "Hunk")
		end,
	})
end)
