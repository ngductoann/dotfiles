-- mason: chỉ TẢI binary (LSP server, formatter, linter). Danh sách: config/tools.lua
-- Lazy: lúc khởi động chỉ thêm thư mục bin của mason vào PATH (LSP server / formatter cần, việc mason.setup
-- vẫn làm); bản thân mason nạp khi gọi :Mason* lần đầu.
local lazy = require("config.lazy")
local tools = require("config.tools")

local root = vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
vim.env.MASON = root
vim.env.PATH = vim.fs.joinpath(root, "bin") .. (vim.fn.has("win32") == 1 and ";" or ":") .. vim.env.PATH

local load = lazy.once(function()
	vim.pack.add({
		"https://github.com/mason-org/mason.nvim",
	})
	require("mason").setup({ PATH = "skip" }) -- đã thêm ở trên

	-- Cài xong server => bật lại cho buffer đang mở
	require("mason-registry"):on(
		"package:install:success",
		vim.schedule_wrap(function() vim.cmd.doautoall("<nomodeline> nvim.lsp.enable FileType") end)
	)
end)
lazy.on_cmd({ "Mason", "MasonInstall", "MasonUninstall", "MasonUninstallAll", "MasonUpdate", "MasonLog" }, load)

-- :MasonInstallAll: cài mọi package còn thiếu trong config/tools.lua
vim.api.nvim_create_user_command("MasonInstallAll", function()
	load()
	local registry = require("mason-registry")
	registry.refresh(vim.schedule_wrap(function()
		local missing = vim.tbl_filter(function(name) return not registry.is_installed(name) end, tools.mason())
		if #missing == 0 then
			return vim.notify("Mason: đã cài đủ")
		end
		vim.cmd.MasonInstall(missing)
	end))
end, { desc = "Mason: cài package còn thiếu" })
