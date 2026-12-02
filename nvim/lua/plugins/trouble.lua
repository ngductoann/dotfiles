-- Trouble: danh sách diagnostics / quickfix / loclist / symbols / LSP ở cửa sổ split. Keymap như LazyVim.
-- Picker snacks vẫn giữ (<leader>sd / sD / sq / sl / ss) để tìm nhanh; Trouble để mở cố định và duyệt bằng [q ]q.
-- Màu: integration "trouble" của base46 (lua/chadrc.lua).
-- Lazy: nạp + setup ở lần dùng đầu tiên (keymap bên dưới hoặc gõ :Trouble)
local trouble = require("config.lazy").add({ "https://github.com/folke/trouble.nvim" }, {
	cmd = "Trouble",
	config = function()
		local t = require("trouble")
		t.setup({
			modes = {
				lsp = { win = { position = "right" } },
			},
		})
		return t
	end,
})

local function cmd(args)
	return function()
		trouble()
		vim.cmd("Trouble " .. args)
	end
end

local map = vim.keymap.set
map("n", "<leader>xx", cmd("diagnostics toggle"), { desc = "Diagnostics (Trouble)" })
map("n", "<leader>xX", cmd("diagnostics toggle filter.buf=0"), { desc = "Buffer Diagnostics (Trouble)" })
map("n", "<leader>cs", cmd("symbols toggle"), { desc = "Symbols (Trouble)" })
map("n", "<leader>cS", cmd("lsp toggle"), { desc = "LSP references/definitions/... (Trouble)" })
map("n", "<leader>xL", cmd("loclist toggle"), { desc = "Location List (Trouble)" })
map("n", "<leader>xQ", cmd("qflist toggle"), { desc = "Quickfix List (Trouble)" })

-- [q ]q: Trouble đang mở => nhảy trong Trouble, không thì :cprev / :cnext (có count)
local function qf_jump(dir)
	return function()
		if package.loaded["trouble"] and require("trouble").is_open() then
			require("trouble")[dir]({ skip_groups = true, jump = true })
		else
			local ok, err = pcall(vim.cmd[dir == "prev" and "cprev" or "cnext"], { count = vim.v.count1 })
			if not ok then
				vim.notify(err, vim.log.levels.ERROR)
			end
		end
	end
end
map("n", "[q", qf_jump("prev"), { desc = "Previous Trouble/Quickfix Item" })
map("n", "]q", qf_jump("next"), { desc = "Next Trouble/Quickfix Item" })
