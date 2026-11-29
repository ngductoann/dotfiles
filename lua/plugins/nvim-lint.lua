vim.pack.add({ "https://github.com/mfussenegger/nvim-lint" })

local lint = require("lint")
local is_file_buffer = require("config.buffer").is_file_buffer
lint.linters_by_ft = {
	dockerfile = { "hadolint" },
	go = { "golangcilint" },
}

local go_config = { ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" }
local hadolint_config = { ".hadolint.yaml", ".hadolint.yml" }
local group = vim.api.nvim_create_augroup("user_lint", { clear = true })
local function lint_file(ev)
	local buf = ev.buf
	local ft = vim.bo[buf].filetype
	local linters = lint.linters_by_ft[ft]
	if not linters then
		return
	end
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or not is_file_buffer(buf) then
		return
	end

	local dir = vim.fs.dirname(name)
	local opts = { cwd = dir }
	if ft == "go" then
		-- gopls đã phân tích Go. Chỉ chạy thêm golangci-lint khi dự án cấu hình nó.
		local config = vim.fs.find(go_config, { path = dir, upward = true, type = "file" })[1]
		if not config or vim.fn.executable("golangci-lint") == 0 or vim.fn.executable("go") == 0 then
			return
		end
		local root = vim.fs.root(buf, { "go.mod", "go.work" })
		opts.cwd = root or dir
		opts.wrap_linter = function(linter)
			-- Giữ cờ theo phiên bản của nvim-lint, thay đối số đích vốn dựa vào cwd lúc require.
			linter.args[#linter.args] = root and dir or name
			table.insert(linter.args, #linter.args, "--config=" .. config)
			return linter
		end
	elseif vim.fn.executable("hadolint") == 0 then
		return
	else
		local config = vim.fs.find(hadolint_config, { path = dir, upward = true, type = "file" })[1]
		if config then
			opts.wrap_linter = function(linter)
				vim.list_extend(linter.args, { "--config", config })
				return linter
			end
		end
	end

	vim.api.nvim_buf_call(buf, function() lint.try_lint(linters, opts) end)
end

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = "dockerfile",
	callback = function(ev)
		if vim.fn.filereadable(vim.api.nvim_buf_get_name(ev.buf)) == 1 then
			lint_file(ev)
		end
	end,
})
vim.api.nvim_create_autocmd("BufWritePost", { group = group, callback = lint_file })
