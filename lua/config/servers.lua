-- Cấu hình riêng cho từng server (mặc định lấy từ nvim-lspconfig).
-- Dùng chung: plugins/lspconfig.lua (bật server) + plugins/mason.lua (tự cài)
local M = {}

-- Inlay hint vtsls: dùng chung cho TS và JS (mỗi ngôn ngữ đọc section riêng)
local ts_hints = {
	parameterNames = { enabled = "literals" },
	parameterTypes = { enabled = true },
	variableTypes = { enabled = false },
	propertyDeclarationTypes = { enabled = true },
	functionLikeReturnTypes = { enabled = true },
	enumMemberValues = { enabled = true },
}

M.servers = {
	lua_ls = {
		package = "lua-language-server",
		cmd = {
			"lua-language-server",
			"--logpath=" .. vim.fn.stdpath("state") .. "/lua_ls",
			"--metapath=" .. vim.fn.stdpath("cache") .. "/lua_ls",
		},
		settings = {
			Lua = {
				workspace = { checkThirdParty = false },
				-- callSnippet Replace: chọn hàm => chèn luôn tham số (thay vì 2 item hàm + snippet)
				completion = { callSnippet = "Replace", keywordSnippet = "Disable" },
				hint = { enable = true, arrayIndex = "Disable", setType = true },
				telemetry = { enable = false },
			},
		},
	},
	vtsls = {
		package = "vtsls",
		settings = {
			vtsls = {
				-- Dùng typescript trong node_modules của project (đúng version, khỏi lệch lỗi)
				autoUseWorkspaceTsdk = true,
				-- Server tự lọc fuzzy + cắt bớt => gửi ít item hơn, menu nhanh hơn ở project lớn
				experimental = { completion = { enableServerSideFuzzyMatch = true, entriesLimit = 200 } },
			},
			typescript = {
				inlayHints = ts_hints,
				updateImportsOnFileMove = { enabled = "always" },
			},
			javascript = { inlayHints = ts_hints, updateImportsOnFileMove = { enabled = "always" } },
		},
	},
	-- basedpyright: fork của pyright, inlay hint/semantic tốt hơn; "standard" để bớt ồn
	basedpyright = { package = "basedpyright", settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } } },
	ruff = {
		package = "ruff",
		on_init = function(client) client.server_capabilities.hoverProvider = false end, -- hover do basedpyright xử lý
	},
	gopls = {
		package = "gopls",
		settings = {
			gopls = {
				staticcheck = true,
				usePlaceholders = true,
				-- Bỏ qua thư mục không phải Go => load workspace nhanh, ít RAM
				directoryFilters = { "-.git", "-node_modules", "-.venv", "-vendor" },
				hints = {
					assignVariableTypes = true,
					compositeLiteralFields = true,
					constantValues = true,
					functionTypeParameters = true,
					parameterNames = true,
					rangeVariableTypes = true,
				},
			},
		},
	},
	clangd = {
		package = "clangd",
		cmd = {
			"clangd",
			"--background-index",
			"-j=" .. math.max(1, math.min(4, math.floor(vim.uv.available_parallelism() / 2))),
			"--clang-tidy",
			"--header-insertion=iwyu",
			"--completion-style=detailed",
		},
	},
	-- Schema (package.json, tsconfig, GitHub workflow, docker-compose...) từ SchemaStore.nvim
	-- (vim.pack.add ở plugins/lspconfig.lua). Nạp catalog trong before_init: chỉ khi server khởi động.
	jsonls = {
		package = "json-lsp",
		settings = { json = { validate = { enable = true } } },
		before_init = function(_, cfg) cfg.settings.json.schemas = require("schemastore").json.schemas() end,
	},
	yamlls = {
		package = "yaml-language-server",
		-- Tắt schemaStore có sẵn của yamlls (tải qua mạng), dùng catalog của SchemaStore.nvim
		settings = { yaml = { keyOrdering = false, schemaStore = { enable = false, url = "" } } },
		before_init = function(_, cfg) cfg.settings.yaml.schemas = require("schemastore").yaml.schemas() end,
	},
	bashls = { package = "bash-language-server" }, -- tự dùng shellcheck để báo lỗi
	taplo = { package = "taplo" },
	dockerls = { package = "dockerfile-language-server" },
	tailwindcss = { package = "tailwindcss-language-server" },
	-- Web: html (linkedEditingRange => sửa thẻ mở/đóng cùng lúc), css/scss/less, emmet (div.foo>li*3)
	html = { package = "html-lsp" },
	cssls = { package = "css-lsp" },
	emmet_language_server = { package = "emmet-language-server" },
	-- Lint JS/TS: mỗi server chỉ khởi động khi project có config của nó
	-- (eslint.config.* / .eslintrc* | .oxlintrc.json / oxlint.config.ts), dùng bản trong
	-- node_modules nếu có. Fix all: <leader>cx (plugins/lspconfig.lua)
	eslint = { package = "eslint-lsp", settings = { format = false } },
	oxlint = { package = "oxlint", workspace_required = true },
	-- Markdown: đi theo link [[...]] / [](file.md#heading), đổi tên heading, symbol
	marksman = { package = "marksman" },
	-- Dùng bản của rustup nếu có trên PATH.
	rust_analyzer = {},
}

return M
