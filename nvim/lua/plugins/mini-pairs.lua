-- Chỉ cần ở insert / cmdline => setup lần đầu vào một trong hai (mapping có hiệu lực ngay phím kế tiếp)
vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, {
	group = vim.api.nvim_create_augroup("user_pairs", { clear = true }),
	once = true,
	callback = function() require("mini.pairs").setup() end,
})

-- vim.g.minipairs_disable: mini.pairs tự đọc mỗi lần gõ (vim.b.minipairs_disable cho từng buffer)
Snacks.toggle({
	name = "Auto Pairs",
	get = function() return not vim.g.minipairs_disable end,
	set = function(state) vim.g.minipairs_disable = not state end,
}):map("<leader>up")
