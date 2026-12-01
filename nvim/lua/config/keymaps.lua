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
-- Tự hỏi xác nhận (mini.bufremove chỉ hiện số buffer) => hiện tên file
local function buf_delete(b)
	b = b == 0 and vim.api.nvim_get_current_buf() or b
	if vim.bo[b].modified then
		local name = vim.api.nvim_buf_get_name(b)
		name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
		local msg = string.format("%s có thay đổi chưa lưu. Vẫn xoá?", name)
		if vim.fn.confirm(msg, "&No\n&Yes", 1, "Question") ~= 2 then
			return
		end
	end
	require("mini.bufremove").delete(b, true)
end
map("n", "<leader>bd", function() buf_delete(0) end, { desc = "Delete buffer" })
map("n", "<leader>bo", function()
	local cur = vim.api.nvim_get_current_buf()
	for _, b in ipairs(vim.api.nvim_list_bufs()) do
		if b ~= cur and vim.bo[b].buflisted then
			buf_delete(b)
		end
	end
end, { desc = "Delete other buffers" })

-- Quickfix / diagnostics
-- cfilter (có sẵn trong nvim): :Cfilter pat giữ mục khớp, :Cfilter! pat bỏ mục khớp (:Lfilter cho loclist)
-- Giao diện + phím trong cửa sổ qf: config/quickfix.lua. ]q [q ]l [l: mặc định của nvim
local qf = require("config.quickfix")
map("n", "<leader>xq", function() qf.toggle(false) end, { desc = "Toggle quickfix" })
map("n", "<leader>xl", function() qf.toggle(true) end, { desc = "Toggle location list" })
-- Diagnostics → list, tự cập nhật khi diagnostic đổi
map("n", "<leader>xx", function() qf.diagnostics() end, { desc = "Diagnostics → quickfix" })
map(
	"n",
	"<leader>xe",
	function() qf.diagnostics({ title = "Errors", severity = vim.diagnostic.severity.ERROR }) end,
	{ desc = "Errors → quickfix" }
)
map("n", "<leader>xX", function() qf.diagnostics({ loclist = true }) end, { desc = "Buffer diagnostics → loclist" })
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
-- nvim 0.12+: float khi nhảy do jump.on_jump trong vim.diagnostic.config (plugins/lspconfig.lua)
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

-- Toggles
map("n", "<leader>uw", "<cmd>setlocal wrap!<cr>", { desc = "Toggle wrap" })
map("n", "<leader>us", "<cmd>setlocal spell!<cr>", { desc = "Toggle spell" })
map("n", "<leader>uf", function()
	vim.g.autoformat = not vim.g.autoformat
	vim.notify("Autoformat (global): " .. (vim.g.autoformat and "on" or "off"))
end, { desc = "Toggle autoformat (global)" })
map("n", "<leader>uF", function()
	vim.b.autoformat = vim.b.autoformat == false
	vim.notify("Autoformat (buffer): " .. (vim.b.autoformat and "on" or "off"))
end, { desc = "Toggle autoformat (buffer)" })
map("n", "<leader>ud", function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end, { desc = "Toggle diagnostics" })
map("n", "<leader>uh", function()
	local on = not vim.lsp.inlay_hint.is_enabled()
	vim.lsp.inlay_hint.enable(on)
	vim.notify("Inlay hints " .. (on and "on" or "off"))
end, { desc = "Toggle inlay hints" })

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
		vim.notify("Không có plugin thừa")
		return
	end
	if vim.fn.confirm("Xoá plugin không dùng?\n" .. table.concat(unused, "\n"), "&Yes\n&No", 2) == 1 then
		vim.pack.del(unused)
	end
end, { desc = "Clean unused plugins" })
