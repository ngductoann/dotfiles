-- nvim-treesitter (nhánh main): chỉ cài parser; highlight / fold / indent bật bằng API có sẵn của nvim
-- :TSUpdate sau khi cài / cập nhật: hook ở config/pack.lua
vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
})

local parsers = {
	"bash",
	"c",
	"cpp",
	"css",
	"diff",
	"dockerfile",
	"gitcommit",
	"go",
	"gomod",
	"html",
	"java",
	"javascript",
	"json",
	"lua",
	"luadoc",
	"make",
	"markdown",
	"markdown_inline",
	"python",
	"query",
	"regex",
	"rust",
	"sql",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"yaml",
}
vim.api.nvim_create_autocmd("UIEnter", {
	once = true,
	callback = vim.schedule_wrap(function()
		if vim.g.treesitter_auto_install ~= false and vim.fn.executable("tree-sitter") == 1 then
			require("nvim-treesitter").install(parsers) -- đã có thì bỏ qua
		end
	end),
})
vim.api.nvim_create_autocmd("FileType", {
	callback = function(ev)
		if not pcall(vim.treesitter.start, ev.buf) then
			return
		end
		vim.wo[0][0].foldmethod = "expr" -- :setlocal, không lây sang buffer không có parser
		vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
		if not vim.tbl_contains({ "python", "yaml" }, vim.bo[ev.buf].filetype) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
