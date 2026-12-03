-- ── Format: conform (format on save; <leader>uf bật/tắt chung, <leader>uF riêng buffer) ──
-- Lazy: nạp sau lần vẽ màn hình đầu (chưa ai :w kịp trước đó)
local map = vim.keymap.set
vim.g.autoformat = true
local prettier = { "prettier" }

require("config.lazy").later(function()
	vim.pack.add({
		"https://github.com/stevearc/conform.nvim",
	})

	require("conform").setup({
		formatters_by_ft = {
			lua = { "stylua" },
			sh = { "shfmt" },
			go = { "goimports" },
			python = { "ruff_organize_imports", "ruff_format" },
			javascript = prettier,
			typescript = prettier,
			javascriptreact = prettier,
			typescriptreact = prettier,
			css = prettier,
			html = prettier,
			json = prettier,
			yaml = prettier,
			markdown = prettier,
			toml = { "taplo" },
		},
		default_format_opts = { lsp_format = "fallback" },
		format_on_save = function(buf)
			if vim.g.autoformat and vim.b[buf].autoformat ~= false and vim.bo[buf].filetype ~= "markdown" then
				return { timeout_ms = 1500 }
			end
		end,
	})
end)
map({ "n", "x" }, "<leader>cf", function() require("conform").format() end, { desc = "Format" })

local toggle = require("config.toggle")
toggle("<leader>uf", "Auto format", function() return vim.g.autoformat end, function(on) vim.g.autoformat = on end)
toggle("<leader>uF", "Auto format (buffer)", function() return vim.b.autoformat ~= false end, function(on) vim.b.autoformat = on end)
