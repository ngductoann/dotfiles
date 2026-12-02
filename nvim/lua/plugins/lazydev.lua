-- Kiểu cho API nvim + plugin khi sửa config Lua (lua_ls); nguồn completion ở plugins/blink.lua
-- Lazy: nạp ở file Lua đầu tiên. Autocmd FileType này tạo trước vim.lsp.enable (config/lsp.lua) => setup xong
-- trước khi lua_ls khởi động cho buffer đó.
require("config.lazy").add({ "https://github.com/folke/lazydev.nvim" }, {
	ft = "lua",
	config = function()
		-- lazydev (ff2cbcb) còn gọi vim.uri_from_bufnr / vim.uri_to_fname, deprecated từ 0.13 (xoá ở 0.15)
		-- => :checkhealth vim.deprecated cảnh báo. Gán sẵn alias trỏ thẳng vim.uri.* để bỏ wrapper deprecate.
		-- Xoá khối này khi lazydev upstream chuyển sang vim.uri.*.
		if vim.fn.has("nvim-0.13") == 1 and rawget(vim, "uri_from_bufnr") == nil then
			vim.uri_from_bufnr = vim.uri.from_buf
			vim.uri_to_fname = vim.uri.to_fname
		end

		require("lazydev").setup({
			-- Kiểu cho vim.uv (luv) chỉ nạp khi file có dùng vim.uv => lua_ls nhẹ hơn
			library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } },
		})
	end,
})
