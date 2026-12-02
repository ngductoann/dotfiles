-- golangci-lint qua LSP (thay nvim-lint). gopls đã phân tích Go => chỉ khởi động khi project có cấu hình
-- golangci-lint: root = thư mục chứa .golangci.* (root_markers của lspconfig còn go.mod / .git => luôn chạy).
-- Binary: mason golangci-lint + golangci-lint-langserver (config/tools.lua).
local markers = { ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" }

return {
	root_dir = function(buf, on_dir)
		local root = vim.fs.root(buf, markers)
		if root then
			on_dir(root)
		end
	end,
}
