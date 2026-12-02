-- Tự đóng / đổi tên thẻ html, jsx, xml...
-- Lazy: setup lần đầu vào insert (plugin chỉ làm việc khi gõ), rồi attach các buffer đã mở
require("config.lazy").add({ "https://github.com/windwp/nvim-ts-autotag" }, {
	event = "InsertEnter",
	config = function()
		-- html: đổi tên thẻ do LSP html lo (linkedEditingRange, config/lsp.lua) => tắt rename
		-- ở đây để 2 bên không cùng sửa thẻ đóng. jsx/tsx/xml vẫn dùng rename của plugin.
		require("nvim-ts-autotag").setup({ per_filetype = { html = { enable_rename = false } } })
		-- Autocmd FileType của plugin chỉ bắt buffer mở sau => attach buffer đã có
		-- (attach đọc buffer hiện tại => chạy trong nvim_buf_call)
		local internal = require("nvim-ts-autotag.internal")
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype ~= "" then
				vim.api.nvim_buf_call(buf, function() pcall(internal.attach, buf) end)
			end
		end
	end,
})
