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
	-- Ký tự như LazyVim: thanh "▎" cho thêm/sửa, tam giác "" cho dòng bị xoá
	gs.setup({
		signs = {
			add = { text = "▎" },
			change = { text = "▎" },
			delete = { text = "" },
			topdelete = { text = "" },
			changedelete = { text = "▎" },
			untracked = { text = "▎" },
		},
		signs_staged = {
			add = { text = "▎" },
			change = { text = "▎" },
			delete = { text = "" },
			topdelete = { text = "" },
			changedelete = { text = "▎" },
		},
		signcolumn = true, -- sign extmark => snacks.statuscolumn dời sang bên phải số dòng
		numhl = false,
		on_attach = function(buf)
			local function m(mode, l, r, desc) map(mode, l, r, { buffer = buf, desc = desc }) end
			m("n", "]h", function() gs.nav_hunk("next") end, "Next hunk")
			m("n", "[h", function() gs.nav_hunk("prev") end, "Prev hunk")
			m({ "n", "x" }, "<leader>ghs", ":Gitsigns stage_hunk<cr>", "Stage hunk")
			m({ "n", "x" }, "<leader>ghr", ":Gitsigns reset_hunk<cr>", "Reset hunk")
			m("n", "<leader>ghS", gs.stage_buffer, "Stage buffer")
			m("n", "<leader>ghR", gs.reset_buffer, "Reset buffer")
			m({ "o", "x" }, "ih", gs.select_hunk, "Hunk")
			m("n", "<leader>ghp", gs.preview_hunk_inline, "Preview hunk")
			m("n", "<leader>ghb", function() gs.blame_line({ full = true }) end, "Blame line")
			m("n", "<leader>ghB", function() gs.blame() end, "Blame buffer")
			m("n", "<leader>ghd", function() diff_toggle(gs) end, "Diff this (toggle)")
		end,
	})
end
Snacks.toggle({
	name = "Git Signs",
	get = function() return package.loaded.gitsigns ~= nil and require("gitsigns.config").config.signcolumn end,
	set = function(state)
		if package.loaded.gitsigns then
			require("gitsigns").toggle_signs(state)
		end
	end,
}):map("<leader>uG")
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("user_gitsigns", { clear = true }),
	once = true,
	callback = function() vim.schedule(gitsigns_setup) end,
})
