-- Danh sách công cụ: MỘT chỗ, chỉ là dữ liệu.
--   plugins/mason.lua: :MasonInstallAll cài mọi package (giá trị của servers + packages)
--   config/lsp.lua:    vim.lsp.enable các key của servers (cấu hình: lspconfig lsp/<tên>.lua + after/lsp/<tên>.lua)
-- Server chưa cài => native bỏ qua (:checkhealth vim.lsp báo "not executable").
local M = {}

-- tên config nvim-lspconfig = tên package mason (false = không cài qua mason, bản trên PATH)
M.servers = {
	-- C / C++ (compile_commands.json) · CMakeLists.txt
	clangd = "clangd",
	neocmake = "neocmakelsp",
	-- Go: golangci-lint chỉ chạy khi project có .golangci.* (after/lsp/golangci_lint_ls.lua)
	gopls = "gopls",
	golangci_lint_ls = "golangci-lint-langserver",
	-- Rust: bản của rustup
	rust_analyzer = false,
	-- Python: basedpyright (kiểu) + ruff (lint, imports)
	basedpyright = "basedpyright",
	ruff = "ruff",
	-- Java (after/lsp/jdtls.lua)
	jdtls = "jdtls",
	-- Web: eslint / oxlint chỉ chạy khi project có config của nó. Fix all: <leader>cx
	vtsls = "vtsls",
	eslint = "eslint-lsp",
	oxlint = "oxlint",
	html = "html-lsp",
	cssls = "css-lsp",
	-- Config / script / docs
	lua_ls = "lua-language-server",
	bashls = "bash-language-server", -- tự dùng shellcheck
	jsonls = "json-lsp",
	yamlls = "yaml-language-server",
	taplo = "taplo",
	dockerls = "dockerfile-language-server",
	marksman = "marksman",
}

-- Formatter / linter (conform, bashls, golangci_lint_ls)
M.packages = { "golangci-lint", "shellcheck", "stylua", "shfmt", "prettier", "goimports" }

function M.mason()
	local list = vim.list_extend({}, M.packages)
	for _, pkg in pairs(M.servers) do
		if pkg then
			list[#list + 1] = pkg
		end
	end
	table.sort(list)
	return list
end

return M
