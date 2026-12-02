-- Mason: CHỈ cài binary (LSP server, linter, formatter) và thêm bin vào PATH.
-- Không bật/cấu hình LSP: cấu hình do nvim-lspconfig (plugins/lspconfig.lua + after/lsp/),
-- vận hành do native vim.lsp (config/lsp.lua).
-- Lazy: LSP chỉ cần bin của mason trên PATH => thêm PATH ngay (như setup() mặc định: prepend). Mason chỉ nạp khi gõ
-- một trong 3 lệnh (không tự cài; các lệnh :Mason… khác có sau khi nạp):
--   :Mason            nạp mason + mở UI
--   :MasonInstallAll  cài mọi package còn thiếu trong danh sách config/tools.lua (thêm tool: sửa danh sách đó;
--                     thay bản của NvChad/ui, xoá ở plugins/nvchad.lua)
--   :MasonUpdateAll   tự cập nhật mọi package đã cài có bản mới
local root = vim.fn.stdpath("data") .. "/mason"
vim.env.MASON = root
if not vim.env.PATH:find(root .. "/bin", 1, true) then
	vim.env.PATH = root .. "/bin:" .. vim.env.PATH
end

local registry -- mason-registry, có sau setup

-- Danh sách package: config/tools.lua (dùng chung với config/lsp.lua)
local tools = require("config.tools")
local packages = vim.list_extend({}, tools.packages)
for _, pkg in pairs(tools.servers) do
	if pkg then
		packages[#packages + 1] = pkg
	end
end

-- Tiến trình: 1 thông báo Snacks.notify (id cố định) cập nhật tại chỗ, mỗi package 1 dòng; giữ tới khi xong hết
-- rồi tự ẩn theo timeout mặc định (lỗi => mức warn)
local ICON = { pending = "󰦖", ok = "", fail = "" }
local function install_all(names, verb)
	local state = {} ---@type table<string, "pending"|"ok"|"fail">
	for _, name in ipairs(names) do
		state[name] = "pending"
	end
	local function render()
		local lines, pending, failed = {}, 0, 0
		for _, name in ipairs(names) do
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
			title = pending > 0 and ("Mason: đang %s %d/%d"):format(verb, #names - pending, #names) or "Mason",
			level = failed > 0 and vim.log.levels.WARN or vim.log.levels.INFO,
			timeout = pending == 0, -- true = timeout mặc định của notifier
		})
	end
	render()
	for _, name in ipairs(names) do
		local function cb(ok)
			vim.schedule(function()
				state[name] = ok and "ok" or "fail"
				render()
			end)
		end
		local ok, pkg = pcall(registry.get_package, name)
		if not ok then
			cb(false)
		elseif pkg:is_installing() then
			pkg:once("install:success", function() cb(true) end)
			pkg:once("install:failed", function() cb(false) end)
		else
			pkg:install({}, cb) -- đã cài => cài lại bản mới nhất của registry (= cập nhật)
		end
	end
end

local mason = require("config.lazy").add({ "https://github.com/mason-org/mason.nvim" }, {
	cmd = "Mason",
	config = function()
		require("mason").setup()
		registry = require("mason-registry")
		-- Cài xong => chỉ phát sự kiện, ai cần (config/lsp.lua, plugins/jdtls.lua) tự xử lý
		registry:on(
			"package:install:success",
			vim.schedule_wrap(
				function(pkg) vim.api.nvim_exec_autocmds("User", { pattern = "MasonPackageInstalled", data = { name = pkg.name } }) end
			)
		)
	end,
})

-- Nạp mason, làm mới registry rồi chạy fn()
local function with_registry(fn)
	mason()
	Snacks.notify.info("Đang làm mới registry…", { id = "mason_install", title = "Mason", timeout = false })
	registry.refresh(vim.schedule_wrap(function(success)
		if not success then
			Snacks.notify.warn("Không cập nhật được registry", { id = "mason_install", title = "Mason" })
			return
		end
		fn()
	end))
end

vim.api.nvim_create_user_command("MasonInstallAll", function()
	with_registry(function()
		local missing = vim.tbl_filter(function(name) return not registry.is_installed(name) end, packages)
		if #missing == 0 then
			Snacks.notify.info(("Đã cài đủ %d package"):format(#packages), { id = "mason_install", title = "Mason" })
			return
		end
		table.sort(missing)
		install_all(missing, "cài")
	end)
end, { desc = "Mason: cài package còn thiếu của config/tools.lua" })

vim.api.nvim_create_user_command("MasonUpdateAll", function()
	with_registry(function()
		local outdated = {}
		for _, pkg in ipairs(registry.get_installed_packages()) do
			local ok, latest = pcall(pkg.get_latest_version, pkg)
			if ok and pkg:get_installed_version() ~= latest then
				outdated[#outdated + 1] = pkg.name
			end
		end
		if #outdated == 0 then
			Snacks.notify.info("Mọi package đã là bản mới nhất", { id = "mason_install", title = "Mason" })
			return
		end
		table.sort(outdated)
		install_all(outdated, "cập nhật")
	end)
end, { desc = "Mason: cập nhật mọi package đã cài" })
