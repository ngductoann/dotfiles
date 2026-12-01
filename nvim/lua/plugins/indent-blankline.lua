vim.pack.add({ "https://github.com/lukas-reineke/indent-blankline.nvim" })

require("ibl").setup({
	debounce = 50,
	indent = { char = "│", tab_char = "│" },
	scope = {
		char = "╎",
		show_start = false,
		show_end = false,
	},
	exclude = {
		filetypes = { "help", "mason", "ministarter", "minipick", "nvim-pack", "oil", "qf", "checkhealth", "bigfile" },
	},
})
