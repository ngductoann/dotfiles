-- Kiểu cho API nvim + plugin khi sửa config Lua (lua_ls); nguồn completion ở plugins/blink.lua
vim.pack.add({ "https://github.com/folke/lazydev.nvim" })

require("lazydev").setup({
	-- Kiểu cho vim.uv (luv) chỉ nạp khi file có dùng vim.uv => lua_ls nhẹ hơn
	library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } },
})
