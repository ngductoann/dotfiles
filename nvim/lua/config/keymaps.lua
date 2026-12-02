-- <C-h/j/k/l>: di chuyển giữa split nvim và pane tmux (vim-tmux-navigator)
local map = vim.keymap.set

map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

map({ "i", "n", "s" }, "<esc>", function()
	vim.cmd("noh")
	if vim.snippet and vim.snippet.active() then
		vim.snippet.stop()
	end
	return "<esc>"
end, { expr = true, desc = "Escape + clear hlsearch" })

map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save" })
map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit all" })

-- Resize split
map("n", "<C-Up>", "<cmd>resize +2<cr>")
map("n", "<C-Down>", "<cmd>resize -2<cr>")
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>")
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>")

-- Split giống tmux (prefix | và -)
map("n", "<leader>|", "<C-w>v", { desc = "Split right" })
map("n", "<leader>-", "<C-w>s", { desc = "Split below" })
map("n", "<leader>wd", "<C-w>c", { desc = "Close window" })

-- Terminal: dùng popup của tmux (prefix + t), không mở terminal trong nvim
-- (tmux-navigator sẽ kẹt <C-h/j/k/l> ở terminal mode)

-- Move lines
map("n", "<A-j>", "<cmd>m .+1<cr>==", { desc = "Move down" })
map("n", "<A-k>", "<cmd>m .-2<cr>==", { desc = "Move up" })
map("x", "<A-j>", ":m '>+1<cr>gv=gv", { desc = "Move down", silent = true })
map("x", "<A-k>", ":m '<-2<cr>gv=gv", { desc = "Move up", silent = true })

map("x", "<", "<gv")
map("x", ">", ">gv")

-- Buffers
-- Chuyển buffer: [b / ]b (mặc định nvim), giữ H / L gốc (đầu / cuối màn hình)
map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Other buffer" })
-- Xoá buffer giữ layout cửa sổ (snacks.bufdelete). Buffer chưa lưu: hỏi "Save changes to <tên>?" Yes/No/Cancel
map("n", "<leader>bd", function() Snacks.bufdelete() end, { desc = "Delete buffer" })
map("n", "<leader>bo", function() Snacks.bufdelete.other() end, { desc = "Delete other buffers" })

-- Tabs
map("n", "<leader><tab>l", "<cmd>tablast<cr>", { desc = "Last Tab" })
map("n", "<leader><tab>o", "<cmd>tabonly<cr>", { desc = "Close Other Tabs" })
map("n", "<leader><tab>f", "<cmd>tabfirst<cr>", { desc = "First Tab" })
map("n", "<leader><tab><tab>", "<cmd>tabnew<cr>", { desc = "New Tab" })
map("n", "<leader><tab>]", "<cmd>tabnext<cr>", { desc = "Next Tab" })
map("n", "<leader><tab>d", "<cmd>tabclose<cr>", { desc = "Close Tab" })
map("n", "<leader><tab>[", "<cmd>tabprevious<cr>", { desc = "Previous Tab" })

-- Quickfix / diagnostics: snacks picker (<leader>sq / sl / sd / sD), Trouble <leader>x* + [q ]q (plugins/trouble.lua),
-- [l ]l mặc định của nvim;
-- :grep / :make tự mở quickfix (config/autocmds.lua)
-- cfilter (có sẵn trong nvim): :Cfilter pat giữ mục khớp, :Cfilter! pat bỏ mục khớp (:Lfilter cho loclist)
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
-- nvim 0.12+: float khi nhảy do jump.on_jump trong vim.diagnostic.config (config/diagnostic.lua)
local function jump(count, sev)
	return function()
		local severity = sev and vim.diagnostic.severity[sev]
		if not vim.diagnostic.jump then -- nvim < 0.11
			return vim.diagnostic[count > 0 and "goto_next" or "goto_prev"]({ severity = severity })
		end
		local opts = { count = count * vim.v.count1, severity = severity }
		if vim.fn.has("nvim-0.12") == 0 then
			opts.float = true -- nvim < 0.12 chưa có on_jump
		end
		vim.diagnostic.jump(opts)
	end
end
map("n", "]e", jump(1, "ERROR"), { desc = "Next error" })
map("n", "[e", jump(-1, "ERROR"), { desc = "Prev error" })

-- Toggles <leader>u*: Snacks.toggle ở plugins/snacks.lua (cần snacks, không có trên nvim < 0.12)

-- Undotree có sẵn (nvim 0.12+): :Undotree
-- packadd (cfilter, undotree) sau khi UI lên: không nằm trên đường khởi động
vim.api.nvim_create_autocmd("UIEnter", {
	once = true,
	callback = vim.schedule_wrap(function()
		vim.cmd.packadd("cfilter")
		if pcall(vim.cmd.packadd, "nvim.undotree") then
			map("n", "<leader>uu", "<cmd>Undotree<cr>", { desc = "Toggle undotree" })
		end
	end),
})

map("n", "<leader>pu", function() vim.pack.update() end, { desc = "Update plugins" })
-- Xoá plugin còn trên đĩa nhưng không còn vim.pack.add trong config
map("n", "<leader>pc", function()
	local unused = vim.iter(vim.pack.get()):filter(function(p) return not p.active end):map(function(p) return p.spec.name end):totable()
	if #unused == 0 then
		Snacks.notify.info("Không có plugin thừa", { title = "vim.pack" })
		return
	end
	if vim.fn.confirm("Xoá plugin không dùng?\n" .. table.concat(unused, "\n"), "&Yes\n&No", 2) == 1 then
		vim.pack.del(unused)
	end
end, { desc = "Clean unused plugins" })
