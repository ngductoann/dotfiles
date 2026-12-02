return {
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
}
