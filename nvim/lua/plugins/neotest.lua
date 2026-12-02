-- Test runner: neotest, chỉ load khi bấm phím test lần đầu (<leader>t...).
-- Adapter: Go (neotest-golang), Python (pytest/unittest), JS/TS (vitest, jest).
-- Java: test qua nvim-jdtls (<leader>dm / <leader>dM ở plugins/jdtls.lua).
-- Debug test (<leader>td) dùng adapter của config/dap.lua (debugpy, delve, js-debug-adapter).
vim.pack.add({
	"https://github.com/nvim-neotest/nvim-nio",
	"https://github.com/nvim-lua/plenary.nvim",
	"https://github.com/nvim-neotest/neotest",
	"https://github.com/fredrikaverpil/neotest-golang",
	"https://github.com/nvim-neotest/neotest-python",
	"https://github.com/marilari88/neotest-vitest",
	"https://github.com/nvim-neotest/neotest-jest",
}, { load = function() end }) -- lazy thật: không source plugin/ lúc startup

local util = require("config.util")

local neotest = util.once(function()
	for _, p in ipairs({ "nvim-nio", "plenary.nvim", "neotest", "neotest-golang", "neotest-python", "neotest-vitest", "neotest-jest" }) do
		vim.cmd.packadd(p)
	end
	local mod = require("neotest")
	mod.setup({
		adapters = {
			-- Debug: adapter "delve" có sẵn ở config/dap.lua (không cần nvim-dap-go).
			-- Hàm => table mới mỗi lần (neotest-golang chèn -test.run vào args, tránh cộng dồn)
			require("neotest-golang")({
				dap_mode = "manual",
				dap_manual_config = function() return { type = "delve", name = "Debug test", request = "launch", mode = "test" } end,
			}),
			require("neotest-python")({}),
			require("neotest-vitest"),
			require("neotest-jest")({}),
		},
		-- Kết quả hiện ngay trên dòng test (virtual text) + sign ở statuscolumn
		status = { virtual_text = true, signs = true },
		output = { open_on_run = false }, -- xem output lỗi: <leader>to
		quickfix = { open = false },
		floating = { border = util.BORDER, max_width = util.FLOAT.max_width },
		icons = { passed = "✓", failed = "✗", running = "⟳", skipped = "○", unknown = "?" },
	})
	return mod
end)

local function run(arg)
	return function() neotest().run.run(arg and arg()) end
end

local map = vim.keymap.set
map("n", "<leader>tt", run(), { desc = "Run nearest test" })
map("n", "<leader>tf", run(function() return vim.fn.expand("%:p") end), { desc = "Run file" })
map("n", "<leader>ta", run(function() return vim.uv.cwd() end), { desc = "Run all (cwd)" })
map("n", "<leader>tl", function() neotest().run.run_last() end, { desc = "Run last" })
map("n", "<leader>td", function()
	require("config.dap")() -- adapter debugpy / delve / js-debug trước khi neotest gọi dap
	neotest().run.run({ strategy = "dap" })
end, { desc = "Debug nearest test" })
map("n", "<leader>tS", function() neotest().run.stop() end, { desc = "Stop" })
map("n", "<leader>ts", function() neotest().summary.toggle() end, { desc = "Summary" })
map("n", "<leader>to", function() neotest().output.open({ enter = true, auto_close = true }) end, { desc = "Output (nearest)" })
map("n", "<leader>tO", function() neotest().output_panel.toggle() end, { desc = "Output panel" })
map("n", "<leader>tw", function() neotest().watch.toggle(vim.fn.expand("%:p")) end, { desc = "Watch file" })
map("n", "]T", function() neotest().jump.next({ status = "failed" }) end, { desc = "Next failed test" })
map("n", "[T", function() neotest().jump.prev({ status = "failed" }) end, { desc = "Prev failed test" })
