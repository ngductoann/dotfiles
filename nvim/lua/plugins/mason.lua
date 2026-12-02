-- Mason: CHỈ cài binary (LSP server, DAP adapter, linter, formatter) và thêm bin vào PATH.
-- Không bật/cấu hình LSP: cấu hình do nvim-lspconfig (plugins/lspconfig.lua + after/lsp/),
-- vận hành do native vim.lsp (config/lsp.lua).
vim.pack.add({ "https://github.com/mason-org/mason.nvim" })

require("mason").setup()
local registry = require("mason-registry")

-- Danh sách package: config/tools.lua (dùng chung với config/lsp.lua)
local tools = require("config.tools")
local packages = vim.list_extend({}, tools.packages)
for _, pkg in pairs(tools.servers) do
	if pkg then
		packages[#packages + 1] = pkg
	end
end

-- Cài xong => chỉ phát sự kiện, ai cần (config/lsp.lua, plugins/jdtls.lua) tự xử lý
registry:on(
	"package:install:success",
	vim.schedule_wrap(
		function(pkg) vim.api.nvim_exec_autocmds("User", { pattern = "MasonPackageInstalled", data = { name = pkg.name } }) end
	)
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
