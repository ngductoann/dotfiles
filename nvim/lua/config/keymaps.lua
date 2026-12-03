local map = vim.keymap.set

map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })
map("n", "<esc>", "<cmd>nohlsearch<cr><esc>")
map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save" })
map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit all" })

map("x", "<", "<gv")
map("x", ">", ">gv")
map("n", "<A-j>", "<cmd>m .+1<cr>==", { desc = "Move down" })
map("n", "<A-k>", "<cmd>m .-2<cr>==", { desc = "Move up" })
map("x", "<A-j>", ":m '>+1<cr>gv=gv", { desc = "Move down", silent = true })
map("x", "<A-k>", ":m '<-2<cr>gv=gv", { desc = "Move up", silent = true })

-- Split / resize
map("n", "<leader>|", "<C-w>v", { desc = "Split right" })
map("n", "<leader>-", "<C-w>s", { desc = "Split below" })
map("n", "<leader>wd", "<C-w>c", { desc = "Close window" })
map("n", "<C-Up>", "<cmd>resize +2<cr>")
map("n", "<C-Down>", "<cmd>resize -2<cr>")
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>")
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>")

-- Buffer: [b ]b mặc định của nvim
map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Other buffer" })
map("n", "<leader>bd", function() require("mini.bufremove").delete() end, { desc = "Delete buffer" })
map("n", "<leader>bo", function()
	local cur = vim.api.nvim_get_current_buf()
	for _, b in ipairs(vim.api.nvim_list_bufs()) do
		if b ~= cur and vim.bo[b].buflisted then
			require("mini.bufremove").delete(b)
		end
	end
end, { desc = "Delete other buffers" })

-- Tab (như bản main)
map("n", "<leader><tab><tab>", "<cmd>tabnew<cr>", { desc = "New Tab" })
map("n", "<leader><tab>d", "<cmd>tabclose<cr>", { desc = "Close Tab" })
map("n", "<leader><tab>o", "<cmd>tabonly<cr>", { desc = "Close Other Tabs" })
map("n", "<leader><tab>]", "<cmd>tabnext<cr>", { desc = "Next Tab" })
map("n", "<leader><tab>[", "<cmd>tabprevious<cr>", { desc = "Previous Tab" })
map("n", "<leader><tab>f", "<cmd>tabfirst<cr>", { desc = "First Tab" })
map("n", "<leader><tab>l", "<cmd>tablast<cr>", { desc = "Last Tab" })

-- Diagnostic: [d ]d mặc định, <C-w>d float; list <leader>xx / xX (config/quickfix.lua)
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map(
	"n",
	"]e",
	function() vim.diagnostic.jump({ count = vim.v.count1, severity = vim.diagnostic.severity.ERROR }) end,
	{ desc = "Next error" }
)
map(
	"n",
	"[e",
	function() vim.diagnostic.jump({ count = -vim.v.count1, severity = vim.diagnostic.severity.ERROR }) end,
	{ desc = "Prev error" }
)

-- <C-h/j/k/l>: đi giữa split nvim và pane tmux. Ở mép (wincmd không đổi cửa sổ) => nhờ tmux chuyển pane
-- (phía tmux: tmux/tmux.conf chuyển phím vào nvim khi pane đang chạy nvim).
for key, dir in pairs({ h = "L", j = "D", k = "U", l = "R" }) do
	map("n", "<C-" .. key .. ">", function()
		local win = vim.api.nvim_get_current_win()
		vim.cmd.wincmd(key)
		if vim.env.TMUX and win == vim.api.nvim_get_current_win() then
			vim.system({ "tmux", "select-pane", "-" .. dir })
		end
	end, { desc = "Window " .. key })
end
-- Báo tmux "pane này có nvim" (@nvim): mở từ yazi / lf… thì nvim chung process group với chúng,
-- pane_current_command ra "yazi" => tmux không chuyển phím vào nvim nếu chỉ dựa vào tên lệnh.
if vim.env.TMUX and vim.env.TMUX_PANE then
	local function flag(on)
		local args = { "tmux", "set", "-p", "-t", vim.env.TMUX_PANE }
		vim.list_extend(args, on and { "@nvim", "1" } or { "-u", "@nvim" })
		return vim.system(args)
	end
	flag(true)
	local group = vim.api.nvim_create_augroup("tmux_nvim_flag", { clear = true })
	vim.api.nvim_create_autocmd("VimResume", {
		group = group,
		callback = function() flag(true) end,
	})
	vim.api.nvim_create_autocmd({ "VimSuspend", "VimLeavePre" }, {
		group = group,
		callback = function() flag(false):wait(500) end, -- đợi xong trước khi nvim thoát / ngủ
	})
end

-- Toggle <leader>u* (option của cửa sổ: :setlocal). Còn lại: uf/uF conform, uh/uc lsp, ug indent + indentscope, up pairs
local toggle = require("config.toggle")
local function wo(name)
	return function() return vim.wo[0][0][name] end, function(on) vim.wo[0][0][name] = on end
end
toggle("<leader>uw", "Wrap", wo("wrap"))
toggle("<leader>us", "Spell", wo("spell"))
toggle("<leader>uL", "Relative number", wo("relativenumber"))
toggle("<leader>ul", "Line number", function() return vim.wo.number end, function(on)
	vim.wo[0][0].number, vim.wo[0][0].relativenumber = on, on
end)
toggle("<leader>ud", "Diagnostics", function() return vim.diagnostic.is_enabled() end, vim.diagnostic.enable)

-- Có sẵn trong nvim, nạp sau khi UI lên
vim.api.nvim_create_autocmd("UIEnter", {
	once = true,
	callback = vim.schedule_wrap(function()
		vim.cmd.packadd("cfilter")
		if pcall(vim.cmd.packadd, "nvim.undotree") then
			map("n", "<leader>uu", "<cmd>Undotree<cr>", { desc = "Undotree" })
		end
	end),
})
