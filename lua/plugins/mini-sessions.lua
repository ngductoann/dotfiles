-- Session (theo cwd), lazy: setup lần đầu dùng => xem config/session.lua
local S = require("config.session")
local map = vim.keymap.set
map("n", "<leader>qs", S.save, { desc = "Save session (cwd)" })
map("n", "<leader>ql", S.load, { desc = "Load session (cwd)" })
map("n", "<leader>qS", S.select, { desc = "Select session" })
map("n", "<leader>qd", S.delete, { desc = "Delete session (cwd)" })
