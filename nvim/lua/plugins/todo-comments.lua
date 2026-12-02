-- Tag comment (TODO/FIX/HACK/WARN/PERF/NOTE/TEST): tô màu + sign, nhảy, tìm trong project (snacks picker).
-- Keymap như LazyVim (bản snacks picker).
-- Lazy: nạp khi mở file đầu tiên (tô màu tag), hoặc khi bấm phím / gõ :TodoQuickFix...
local todo = require("config.lazy").add({ "https://github.com/folke/todo-comments.nvim" }, {
	event = { "BufReadPost", "BufNewFile" },
	cmd = { "TodoQuickFix", "TodoLocList", "TodoTrouble" },
	config = function()
		local t = require("todo-comments")
		t.setup({ highlight = { exclude = { "bigfile" } } })
		return t
	end,
})

local fixme = { "TODO", "FIX", "FIXME" }

local map = vim.keymap.set
map("n", "]t", function() todo().jump_next() end, { desc = "Next Todo Comment" })
map("n", "[t", function() todo().jump_prev() end, { desc = "Previous Todo Comment" })
map("n", "<leader>st", function()
	todo()
	Snacks.picker.todo_comments()
end, { desc = "Todo" })
map("n", "<leader>sT", function()
	todo()
	Snacks.picker.todo_comments({ keywords = fixme })
end, { desc = "Todo/Fix/Fixme" })
