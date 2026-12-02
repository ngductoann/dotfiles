return {
	cmd = {
		"clangd",
		"--background-index",
		"-j=" .. math.max(1, math.min(4, math.floor(vim.uv.available_parallelism() / 2))),
		"--clang-tidy",
		"--header-insertion=iwyu",
		"--completion-style=detailed",
	},
}
