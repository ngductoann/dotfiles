-- nvim-lspconfig: chỉ CẤP cấu hình server (lsp/<tên>.lua trên runtimepath); override ở after/lsp/<tên>.lua.
-- Bật server + keymap: config/lsp.lua (native vim.lsp)
vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig",
})
