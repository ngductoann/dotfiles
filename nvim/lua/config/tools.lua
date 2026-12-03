-- Danh sách công cụ: MỘT chỗ duy nhất, chỉ là dữ liệu (không side effect).
--   plugins/mason.lua: cài mọi package bên dưới (giá trị của `servers` + `packages`)
--   config/lsp.lua:    vim.lsp.enable các key của `servers` (cấu hình: lspconfig lsp/<tên>.lua + after/lsp/<tên>.lua)
local M = {}

-- LSP server: tên config nvim-lspconfig = tên package mason (false = không cài qua mason)
M.servers = {
	lua_ls = "lua-language-server",
	vtsls = "vtsls",
	basedpyright = "basedpyright",
	ruff = "ruff",
	gopls = "gopls",
	-- golangci-lint: chỉ chạy khi project có .golangci.* (after/lsp/golangci_lint_ls.lua)
	golangci_lint_ls = "golangci-lint-langserver",
	clangd = "clangd",
	jsonls = "json-lsp",
	yamlls = "yaml-language-server",
	bashls = "bash-language-server", -- tự dùng shellcheck để báo lỗi
	taplo = "taplo",
	dockerls = "dockerfile-language-server",
	tailwindcss = "tailwindcss-language-server",
	-- Web: html (linkedEditingRange => sửa thẻ mở/đóng cùng lúc), css/scss/less, emmet (div.foo>li*3)
	html = "html-lsp",
	cssls = "css-lsp",
	emmet_language_server = "emmet-language-server",
	-- Lint JS/TS: mỗi server chỉ khởi động khi project có config của nó. Fix all: <leader>cx
	eslint = "eslint-lsp",
	oxlint = "oxlint",
	-- Markdown: đi theo link [[...]] / [](file.md#heading), đổi tên heading, symbol
	marksman = "marksman",
	rust_analyzer = false, -- bản của rustup trên PATH
}

-- Package mason khác (không bật qua vim.lsp.enable)
M.packages = {
	"jdtls", -- client do nvim-jdtls quản lý (plugins/jdtls.lua)
	"copilot-language-server", -- bật/tắt bằng <leader>ue (plugins/copilot.lua)
	-- DAP adapter (plugins/dap.lua)
	"delve",
	"debugpy",
	"js-debug-adapter",
	"codelldb",
	"java-debug-adapter", -- bundle của jdtls (plugins/jdtls.lua)
	"java-test",
	-- Lint / format
	"golangci-lint", -- binary cho golangci_lint_ls
	"shellcheck",
	"stylua",
	"shfmt",
	"prettier",
	"goimports",
}

return M
