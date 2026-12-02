-- Test runner: neotest, chỉ load khi bấm phím test lần đầu (<leader>t...).
-- Adapter: Go (neotest-golang), Python (pytest/unittest), JS/TS (vitest, jest).
-- Java: test qua overseer (maven / gradle, lua/overseer/template/user/java.lua).
local util = require("config.util")

local neotest = require("config.lazy").add({
	"https://github.com/nvim-neotest/nvim-nio",
	"https://github.com/nvim-lua/plenary.nvim",
	"https://github.com/nvim-neotest/neotest",
	"https://github.com/fredrikaverpil/neotest-golang",
	"https://github.com/nvim-neotest/neotest-python",
	"https://github.com/marilari88/neotest-vitest",
	"https://github.com/nvim-neotest/neotest-jest",
}, {
	cmd = "Neotest",
	config = function()
		local mod = require("neotest")
		mod.setup({
			adapters = {
				require("neotest-golang")({}),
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
	end,
})

local function run(arg)
	return function() neotest().run.run(arg and arg()) end
end

local map = vim.keymap.set
map("n", "<leader>tt", run(), { desc = "Run nearest test" })
map("n", "<leader>tf", run(function() return vim.fn.expand("%:p") end), { desc = "Run file" })
map("n", "<leader>ta", run(function() return vim.uv.cwd() end), { desc = "Run all (cwd)" })
map("n", "<leader>tl", function() neotest().run.run_last() end, { desc = "Run last" })
map("n", "<leader>tS", function() neotest().run.stop() end, { desc = "Stop" })
map("n", "<leader>ts", function() neotest().summary.toggle() end, { desc = "Summary" })
map("n", "<leader>to", function() neotest().output.open({ enter = true, auto_close = true }) end, { desc = "Output (nearest)" })
map("n", "<leader>tO", function() neotest().output_panel.toggle() end, { desc = "Output panel" })
map("n", "<leader>tw", function() neotest().watch.toggle(vim.fn.expand("%:p")) end, { desc = "Watch file" })
map("n", "]T", function() neotest().jump.next({ status = "failed" }) end, { desc = "Next failed test" })
map("n", "[T", function() neotest().jump.prev({ status = "failed" }) end, { desc = "Prev failed test" })
