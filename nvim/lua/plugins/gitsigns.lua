-- Git: dấu ở statuscolumn (config/statuscolumn.lua), nhánh + diff ở statusline, thao tác hunk <leader>gh*
-- Lazy: nạp sau lần vẽ màn hình đầu; setup tự gắn vào các buffer đã mở.
local map = vim.keymap.set

-- Đóng cửa sổ diff của gitsigns (buffer gitsigns://) trong tab hiện tại; true nếu có đóng
local function diff_close()
	local closed = false
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win)):match("^gitsigns://") then
			vim.api.nvim_win_close(win, true)
			closed = true
		end
	end
	if closed then
		vim.cmd("diffoff!")
	end
	return closed
end

-- q trong cửa sổ diff gitsigns: đóng luôn
vim.api.nvim_create_autocmd("BufWinEnter", {
	group = vim.api.nvim_create_augroup("user_gitsigns_diff", { clear = true }),
	pattern = "gitsigns://*",
	callback = function(ev) map("n", "q", diff_close, { buffer = ev.buf, desc = "Close diff" }) end,
})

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
			m("n", "<leader>ghd", function()
				if not diff_close() then
					gs.diffthis()
				end
			end, "Diff this (toggle)")
			m({ "o", "x" }, "ih", gs.select_hunk, "Hunk")
		end,
	})
end)
