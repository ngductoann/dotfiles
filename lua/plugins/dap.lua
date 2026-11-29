-- Debug: nvim-dap + nvim-dap-view, chỉ load khi bấm phím debug lần đầu.
-- Adapter (mason, tự cài ở plugins/mason.lua): delve (Go), debugpy (Python), js-debug-adapter (JS/TS), codelldb (C/C++/Rust)
vim.pack.add({
	"https://github.com/mfussenegger/nvim-dap",
	"https://github.com/igorlfs/nvim-dap-view",
}, { load = function() end }) -- lazy thật: không source plugin/ lúc startup

local dap = require("config.dap")

local map = vim.keymap.set
map("n", "<leader>db", function() dap().toggle_breakpoint() end, { desc = "Toggle breakpoint" })
map("n", "<leader>dB", function() dap().set_breakpoint(vim.fn.input("Condition: ")) end, { desc = "Conditional breakpoint" })
map("n", "<leader>dc", function() dap().continue() end, { desc = "Continue / start" })
map("n", "<leader>dC", function() dap().run_to_cursor() end, { desc = "Run to cursor" })
map("n", "<leader>dn", function() dap().step_over() end, { desc = "Step over" })
map("n", "<leader>di", function() dap().step_into() end, { desc = "Step into" })
map("n", "<leader>do", function() dap().step_out() end, { desc = "Step out" })
map("n", "<leader>dl", function() dap().run_last() end, { desc = "Run last" })
map("n", "<leader>dt", function() dap().terminate() end, { desc = "Terminate" })
map("n", "<leader>dv", function()
	dap()
	require("dap-view").toggle()
end, { desc = "Toggle debug view" })
map({ "n", "x" }, "<leader>dw", function()
	dap()
	require("dap-view").add_expr()
end, { desc = "Watch expression" })
