-- Kiểu cho API nvim + plugin khi sửa code Lua cho nvim (thay lazydev, không cần plugin):
-- project KHÔNG tự cấu hình lua_ls (.luarc.json / .luarc.jsonc / .emmyrc.json) => thêm vào workspace.library
--   $VIMRUNTIME/lua (vim.*), luv (vim.uv), lua/ của plugin đang nạp (MiniPick, require("conform")…)
-- Bỏ nvim-lspconfig (≈450 file config cũ, config này không require) và SchemaStore (chỉ là dữ liệu): nạp chậm, vô ích.
local SKIP = { ["nvim-lspconfig"] = true, ["SchemaStore.nvim"] = true }

local function nvim_library()
	local lib = { vim.env.VIMRUNTIME .. "/lua", "${3rd}/luv/library" }
	local pack = vim.fs.joinpath(vim.fn.stdpath("data"), "site", "pack")
	for _, dir in ipairs(vim.api.nvim_list_runtime_paths()) do
		local lua = dir .. "/lua"
		if vim.startswith(dir, pack) and not SKIP[vim.fs.basename(dir)] and vim.uv.fs_stat(lua) then
			lib[#lib + 1] = lua
		end
	end
	return lib
end

return {
	cmd = {
		"lua-language-server",
		"--logpath=" .. vim.fn.stdpath("state") .. "/lua_ls",
		"--metapath=" .. vim.fn.stdpath("cache") .. "/lua_ls",
	},
	-- Chạy trước khi nvim chốt settings gửi cho server => sửa thẳng config.settings
	before_init = function(_, config)
		for _, name in ipairs({ ".luarc.json", ".luarc.jsonc", ".emmyrc.json" }) do
			if config.root_dir and vim.uv.fs_stat(vim.fs.joinpath(config.root_dir, name)) then
				return
			end
		end
		local Lua = config.settings.Lua
		Lua.runtime = { version = "LuaJIT" }
		Lua.workspace.library = nvim_library()
	end,
	settings = {
		Lua = {
			workspace = { checkThirdParty = false },
			-- callSnippet Replace: chọn hàm => chèn luôn tham số (thay vì 2 item hàm + snippet)
			completion = { callSnippet = "Replace", keywordSnippet = "Disable" },
			hint = { enable = true, arrayIndex = "Disable", setType = true },
			telemetry = { enable = false },
		},
	},
}
