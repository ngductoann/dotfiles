-- Schema (package.json, tsconfig, GitHub workflow, docker-compose...) từ SchemaStore.nvim
-- (vim.pack.add ở plugins/lspconfig.lua). Nạp catalog trong before_init: chỉ khi server khởi động.
return {
	settings = { json = { validate = { enable = true } } },
	before_init = function(_, cfg) cfg.settings.json.schemas = require("schemastore").json.schemas() end,
}
