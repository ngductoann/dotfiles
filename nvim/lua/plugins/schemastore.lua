-- SchemaStore.nvim: chỉ là catalog JSON schema (package.json, tsconfig, GitHub workflow, docker-compose…)
-- cho jsonls / yamlls, nạp lúc server khởi động (before_init ở after/lsp/jsonls.lua, after/lsp/yamlls.lua)
vim.pack.add({
	"https://github.com/b0o/SchemaStore.nvim",
})
