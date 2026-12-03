-- Tắt schemaStore có sẵn của yamlls (tải qua mạng), dùng catalog của SchemaStore.nvim (plugins/schemastore.lua)
return {
	settings = { yaml = { keyOrdering = false, schemaStore = { enable = false, url = "" } } },
	before_init = function(_, cfg) cfg.settings.yaml.schemas = require("schemastore").yaml.schemas() end,
}
