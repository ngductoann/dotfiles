-- Snippet: LuaSnip (engine cho blink, xem plugins/blink.lua: snippets.preset = "luasnip")
--   friendly-snippets + snippet VSCode của mình ở snippets/ (snippets/<ft>.json + snippets/package.json)
-- Build jsregexp (tuỳ chọn) sau khi cài / cập nhật: hook ở config/pack.lua
-- Lazy: M.load() do blink gọi lúc setup (sau lần vẽ màn hình đầu, plugins/blink.lua).

local M = {}

M.load = require("config.lazy").once(function()
	vim.pack.add({
		"https://github.com/rafamadriz/friendly-snippets",
		{ src = "https://github.com/L3MON4D3/LuaSnip", version = vim.version.range("2.*") },
	})

	require("luasnip").setup({
		history = true,
		delete_check_events = "TextChanged",
	})

	local vscode = require("luasnip.loaders.from_vscode")
	vscode.lazy_load()
	vscode.lazy_load({ paths = { vim.fn.stdpath("config") .. "/snippets" } })
	-- lazy_load nạp snippet theo filetype ở BufWinEnter / FileType (autocmd trong plugin/luasnip.lua, mới có từ giờ)
	-- => buffer mở trước lúc nạp phải nạp tay
	local loaders = require("luasnip.loaders")
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			loaders.load_lazy_loaded(buf)
		end
	end
end)

return M
