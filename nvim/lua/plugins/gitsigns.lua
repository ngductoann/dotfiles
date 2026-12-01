-- Không source plugin/ lúc startup (plugin/gitsigns.lua tự gọi setup() mặc định => setup 2 lần)
vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" }, { load = function() end })

local map = vim.keymap.set

-- Đóng cửa sổ diff của gitsigns (buffer gitsigns://) trong tab hiện tại; true nếu có đóng
local function diff_close()
	local closed = false
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
		if name:match("^gitsigns://") then
			vim.api.nvim_win_close(win, true)
			closed = true
		end
	end
	if closed then
		vim.cmd("diffoff!")
	end
	return closed
end

local function diff_toggle(gs)
	if not diff_close() then
		gs.diffthis()
	end
end

-- q trong cửa sổ diff gitsigns: đóng luôn
vim.api.nvim_create_autocmd("BufWinEnter", {
	group = vim.api.nvim_create_augroup("user_gitsigns_diff", { clear = true }),
	pattern = "gitsigns://*",
	callback = function(ev) map("n", "q", diff_close, { buffer = ev.buf, desc = "Close diff" }) end,
})

-- Git signs: setup khi mở file đầu tiên (gitsigns tự attach mọi buffer đã load)
local function gitsigns_setup()
	vim.cmd.packadd({ "gitsigns.nvim", bang = true }) -- packadd!: chỉ thêm rtp, bỏ setup() mặc định
	local gs = require("gitsigns")
	local signs = {
		add = { text = "▏" },
		change = { text = "▏" },
		delete = { text = "▏" },
		topdelete = { text = "▏" },
		changedelete = { text = "▏" },
		untracked = { text = "▏" },
	}
	gs.setup({
		signs = signs,
		signs_staged = signs,
		signcolumn = false,
		numhl = false,
		on_attach = function(buf)
			local function m(mode, l, r, desc) map(mode, l, r, { buffer = buf, desc = desc }) end
			m("n", "]h", function() gs.nav_hunk("next") end, "Next hunk")
			m("n", "[h", function() gs.nav_hunk("prev") end, "Prev hunk")
			m({ "n", "x" }, "<leader>gs", ":Gitsigns stage_hunk<cr>", "Stage hunk")
			m({ "n", "x" }, "<leader>gr", ":Gitsigns reset_hunk<cr>", "Reset hunk")
			m("n", "<leader>gS", gs.stage_buffer, "Stage buffer")
			m("n", "<leader>gR", gs.reset_buffer, "Reset buffer")
			m({ "o", "x" }, "ih", gs.select_hunk, "Hunk")
			m("n", "<leader>gp", gs.preview_hunk_inline, "Preview hunk")
			m("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
			m("n", "<leader>gd", function() diff_toggle(gs) end, "Diff this (toggle)")
		end,
	})
	-- Bật renderer statuscolumn trước khi Gitsigns cập nhật hunk lần đầu.
	gs.statuscolumn(0, 1)
end
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("user_gitsigns", { clear = true }),
	once = true,
	callback = function() vim.schedule(gitsigns_setup) end,
})
