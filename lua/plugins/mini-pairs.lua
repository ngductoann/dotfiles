-- Chỉ cần ở insert / cmdline => setup lần đầu vào một trong hai (mapping có hiệu lực ngay phím kế tiếp)
vim.api.nvim_create_autocmd({ "InsertEnter", "CmdlineEnter" }, {
	group = vim.api.nvim_create_augroup("user_pairs", { clear = true }),
	once = true,
	callback = function() require("mini.pairs").setup() end,
})
