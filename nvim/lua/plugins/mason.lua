vim.pack.add({ "https://github.com/mason-org/mason.nvim" })

-- Mason thêm bin vào PATH trước khi bật LSP. Chỉ vim.lsp.enable quản lý server.
require("mason").setup()
local registry = require("mason-registry")

local server_by_package = {}
local packages = {
	"jdtls", -- nvim-jdtls quản lý client
	"delve",
	"debugpy",
	"js-debug-adapter",
	"codelldb",
	"java-debug-adapter",
	"java-test",
	"hadolint",
	"golangci-lint",
	"shellcheck",
	"stylua",
	"shfmt",
	"prettier",
	"goimports",
}
for name, server in pairs(require("config.servers").servers) do
	if server.package then
		server_by_package[server.package] = name
		packages[#packages + 1] = server.package
	end
end

registry:on(
	"package:install:success",
	vim.schedule_wrap(function(pkg)
		local server = server_by_package[pkg.name]
		if server then
			vim.lsp.enable(server)
		elseif pkg.name == "jdtls" then
			-- Khởi động cho các buffer Java đang mở khi cài xong.
			for _, buf in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "java" then
					vim.api.nvim_buf_call(buf, function() vim.cmd("doautocmd <nomodeline> user_java FileType java") end)
				end
			end
		end
	end)
)

local function ensure_installed()
	local missing = vim.tbl_filter(function(name) return not registry.is_installed(name) end, packages)
	if #missing == 0 then
		return
	end
	table.sort(missing)
	vim.notify("Mason: đang cài " .. table.concat(missing, ", "))
	registry.refresh(vim.schedule_wrap(function(success)
		if not success then
			vim.notify("Mason: không cập nhật được registry", vim.log.levels.WARN)
			return
		end
		for _, name in ipairs(missing) do
			if not registry.is_installed(name) then
				local ok, pkg = pcall(registry.get_package, name)
				if not ok then
					vim.notify("Mason: không có package " .. name, vim.log.levels.WARN)
				elseif not pkg:is_installing() then
					pkg:install({}, function(installed)
						if not installed then
							vim.schedule(function() vim.notify("Mason: lỗi cài " .. name .. " (xem :MasonLog)", vim.log.levels.WARN) end)
						end
					end)
				end
			end
		end
	end))
end

-- Thường nạp sau UIEnter (init.lua: khi mở file đầu tiên) => chạy luôn, không chờ event
local function auto_install()
	if vim.g.mason_auto_install ~= false then
		vim.defer_fn(ensure_installed, 500)
	end
end
if vim.v.vim_did_enter == 1 then
	auto_install()
else
	vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = auto_install })
end

vim.keymap.set("n", "<leader>cm", "<cmd>Mason<cr>", { desc = "Mason" })
