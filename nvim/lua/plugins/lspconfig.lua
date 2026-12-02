-- nvim-lspconfig: CHỈ cung cấp cấu hình kết nối server (lsp/<tên>.lua trên runtimepath: cmd, filetypes,
-- root_markers...). Override riêng: after/lsp/<tên>.lua (native tự gộp, sau lspconfig).
-- Cài binary: plugins/mason.lua. Bật server, keymap, codelens...: config/lsp.lua (native vim.lsp).
vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig",
	"https://github.com/b0o/SchemaStore.nvim", -- schema cho jsonls / yamlls (after/lsp/)
})
