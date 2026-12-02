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

-- Tiến trình cài: 1 thông báo Snacks.notify (id cố định) cập nhật tại chỗ, mỗi package 1 dòng; giữ tới khi cài xong
-- hết rồi tự ẩn theo timeout mặc định (lỗi => mức warn)
local ICON = { pending = "󰦖", ok = "", fail = "" }
local function ensure_installed()
	local missing = vim.tbl_filter(function(name) return not registry.is_installed(name) end, packages)
	if #missing == 0 then
		return
	end
	table.sort(missing)
	local state = {} ---@type table<string, "pending"|"ok"|"fail">
	for _, name in ipairs(missing) do
		state[name] = "pending"
	end
	local function render()
		local lines, pending, failed = {}, 0, 0
		for _, name in ipairs(missing) do
			local st = state[name]
			pending = pending + (st == "pending" and 1 or 0)
			failed = failed + (st == "fail" and 1 or 0)
			lines[#lines + 1] = ICON[st] .. " " .. name
		end
		if pending == 0 and failed > 0 then
			lines[#lines + 1] = "Xem :MasonLog"
		end
		Snacks.notify(lines, {
			id = "mason_install",
			title = pending > 0 and ("Mason: đang cài %d/%d"):format(#missing - pending, #missing) or "Mason",
			level = failed > 0 and vim.log.levels.WARN or vim.log.levels.INFO,
			timeout = pending == 0, -- true = timeout mặc định của notifier
		})
	end
	local function done(name, ok)
		state[name] = ok and "ok" or "fail"
		render()
	end
	render()
	registry.refresh(vim.schedule_wrap(function(success)
		if not success then
			Snacks.notifier.hide("mason_install")
			Snacks.notify.warn("Không cập nhật được registry", { title = "Mason" })
			return
		end
		for _, name in ipairs(missing) do
			local ok, pkg = pcall(registry.get_package, name)
			if registry.is_installed(name) then
				done(name, true)
			elseif not ok then
				done(name, false)
			else
				-- Đang cài từ trước (:Mason): vẫn theo dõi qua handle hiện có
				local function cb(installed)
					vim.schedule(function() done(name, installed) end)
				end
				if pkg:is_installing() then
					pkg:once("install:success", function() cb(true) end)
					pkg:once("install:failed", function() cb(false) end)
				else
					pkg:install({}, cb)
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
