-- Tag comment (TODO/FIX/HACK/WARN/PERF/NOTE/TEST): tô màu + sign, nhảy, tìm trong project (snacks picker).
-- Keymap như LazyVim (bản snacks picker).
vim.pack.add({ "https://github.com/folke/todo-comments.nvim" })

local todo = require("todo-comments")
todo.setup({
	highlight = { exclude = { "bigfile" } },
})

local fixme = { "TODO", "FIX", "FIXME" }

local map = vim.keymap.set
map("n", "]t", function() todo.jump_next() end, { desc = "Next Todo Comment" })
map("n", "[t", function() todo.jump_prev() end, { desc = "Previous Todo Comment" })
map("n", "<leader>st", function() Snacks.picker.todo_comments() end, { desc = "Todo" })
map("n", "<leader>sT", function() Snacks.picker.todo_comments({ keywords = fixme }) end, { desc = "Todo/Fix/Fixme" })
