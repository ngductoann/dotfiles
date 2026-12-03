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

-- Diagnostic: [d ]d mặc định, <C-w>d float
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "<leader>xq", function() vim.diagnostic.setqflist() end, { desc = "Diagnostics → quickfix" })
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

-- Plugin
map("n", "<leader>pu", function() vim.pack.update() end, { desc = "Update plugins" })
-- Các nhánh git dùng chung thư mục plugin => plugin còn trong nvim-pack-lock.json của nhánh khác (vd main) thì giữ,
-- không thì về nhánh đó phải tải lại
local function used_by_other_branches()
	local dir, keep = vim.fn.stdpath("config"), {}
	local refs = vim.system({ "git", "-C", dir, "for-each-ref", "--format=%(HEAD)%(refname:short)", "refs/heads" }, { text = true }):wait()
	for line in (refs.stdout or ""):gmatch("[^\n]+") do
		local branch = line:match("^ (.+)") -- "*" = nhánh hiện tại
		if branch then
			local res = vim.system({ "git", "-C", dir, "show", branch .. ":./nvim-pack-lock.json" }, { text = true }):wait()
			local ok, lock = pcall(vim.json.decode, res.code == 0 and res.stdout or "")
			for name in pairs(ok and type(lock) == "table" and lock.plugins or {}) do
				keep[name] = branch
			end
		end
	end
	return keep
end
map("n", "<leader>pc", function()
	local keep, unused, kept = used_by_other_branches(), {}, 0
	for _, p in ipairs(vim.pack.get()) do
		if not p.active then
			if keep[p.spec.name] then
				kept = kept + 1
			else
				unused[#unused + 1] = p.spec.name
			end
		end
	end
	local note = kept > 0 and ("\n(giữ %d plugin nhánh khác còn dùng)"):format(kept) or ""
	if #unused == 0 then
		return vim.notify("Không có plugin thừa" .. note)
	end
	if vim.fn.confirm("Xoá plugin không dùng?\n" .. table.concat(unused, "\n") .. note, "&Yes\n&No", 2) == 1 then
		vim.pack.del(unused)
	end
end, { desc = "Clean unused plugins" })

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
