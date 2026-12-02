vim.pack.add({ "https://github.com/stevearc/conform.nvim" })

local conform = require("conform")
local is_file_buffer = require("config.util").is_file_buffer
local prettier = { "prettier" }
local clang_format = { ".clang-format", "_clang-format" }
local lsp_by_ft = { c = "clangd", cpp = "clangd", java = "jdtls", rust = "rust_analyzer" }
local formatters_by_ft = {
	lua = { "stylua" },
	sh = { "shfmt" },
	bash = { "shfmt" },
	go = { "goimports" }, -- = gofmt + sửa import: chuẩn chung, không tạo diff lạ ở repo dùng gofmt
	python = { "ruff_organize_imports", "ruff_format" },
	javascript = prettier,
	typescript = prettier,
	javascriptreact = prettier,
	typescriptreact = prettier,
	css = prettier,
	scss = prettier,
	html = prettier,
	json = prettier,
	jsonc = prettier,
	yaml = prettier,
	markdown = prettier,
	toml = { "taplo" },
}

local function can_format(buf) return is_file_buffer(buf) and vim.bo[buf].modifiable end

local function has_lsp_style(buf, ft, client)
	if ft == "rust" then
		return true
	elseif ft == "c" or ft == "cpp" then
		return vim.fs.root(buf, clang_format) ~= nil
	elseif ft == "java" then
		if vim.tbl_get(client.settings or {}, "java", "format", "settings", "url") then
			return true
		end
		local eclipse_root = vim.fs.root(
			buf,
			function(name, path) return name == ".settings" and vim.uv.fs_stat(path .. "/.settings/org.eclipse.jdt.core.prefs") ~= nil end
		)
		return eclipse_root ~= nil
	end
	return false
end

conform.setup({
	formatters_by_ft = formatters_by_ft,
	default_format_opts = { lsp_format = "fallback" },
	notify_no_formatters = false,
	-- Format trước khi ghi để :wq và các autocmd sau ghi thấy cùng nội dung.
	format_on_save = function(buf)
		local ft = vim.bo[buf].filetype
		if not vim.g.autoformat or vim.b[buf].autoformat == false or ft == "markdown" or not can_format(buf) then
			return
		end

		local formatter = formatters_by_ft[ft]
		if formatter then
			if formatter == prettier then
				-- Chỉ autoformat khi dự án có cấu hình Prettier.
				local info = conform.get_formatter_info("prettier", buf)
				if not (info.available and info.cwd) then
					return
				end
				return { lsp_format = "never", timeout_ms = 1500 }
			end
			return { lsp_format = "never" }
		end

		local name = lsp_by_ft[ft]
		if name then
			local client = vim.lsp.get_clients({ bufnr = buf, name = name, method = "textDocument/formatting" })[1]
			if client and has_lsp_style(buf, ft, client) then
				return { lsp_format = "fallback", id = client.id }
			end
		end
	end,
})

-- gq giữ hành vi gốc, dùng <leader>cf để format cả buffer hoặc vùng chọn.
vim.keymap.set({ "n", "x" }, "<leader>cf", function()
	local buf = vim.api.nvim_get_current_buf()
	if can_format(buf) then
		local ft = vim.bo[buf].filetype
		local started = conform.format({ bufnr = buf, name = lsp_by_ft[ft] })
		if not started and (formatters_by_ft[ft] or lsp_by_ft[ft]) then
			Snacks.notify.warn("Không có formatter cho " .. ft .. " (xem :ConformInfo)", { title = "Conform" })
		end
	end
end, { desc = "Format" })
