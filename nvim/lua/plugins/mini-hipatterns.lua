-- Màu hex (#rrggbb): ô màu ngay trước mã màu (util.COLOR_SWATCH), mini.hipatterns (mini.nvim, vim.pack.add ở
-- plugins/mini-icons.lua). Màu từ LSP (documentColor: cssls, tailwindcss...) do native vim.lsp.document_color vẽ
-- cùng kiểu ô (config/lsp.lua) => buffer có server documentColor thì tắt highlighter hex, tránh hai ô cho một mã.
-- Bigfile: snacks đặt vim.b.minihipatterns_disable (plugins/snacks.lua).
local hipatterns = require("mini.hipatterns")

local function has_lsp_color(buf)
	return package.loaded["vim.lsp"] ~= nil and #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/documentColor" }) > 0
end

hipatterns.setup({
	highlighters = {
		hex_color = hipatterns.gen_highlighter.hex_color({
			style = "inline",
			inline_text = require("config.util").COLOR_SWATCH,
			filter = function(buf) return not has_lsp_color(buf) end,
		}),
	},
})

-- Server attach / detach => vẽ lại buffer để bật / tắt highlighter hex. schedule: lúc LspDetach client vẫn còn gắn
vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
	group = vim.api.nvim_create_augroup("user_hipatterns_lsp", { clear = true }),
	callback = function(ev)
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(ev.buf) and vim.list_contains(hipatterns.get_enabled_buffers(), ev.buf) then
				hipatterns.update(ev.buf)
			end
		end)
	end,
})
