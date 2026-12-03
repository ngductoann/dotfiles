-- Đường thụt lề của scope hiện tại; textobject ii / ai, nhảy [i / ]i
require("mini.indentscope").setup({
	symbol = "╎",
	draw = { animation = require("mini.indentscope").gen_animation.none() },
	options = { try_as_border = true },
})
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "help", "ministarter", "oil", "mininotify", "minipick", "qf", "checkhealth", "man", "mason", "nvim-pack" },
	callback = function(ev) vim.b[ev.buf].miniindentscope_disable = true end,
})
-- Bật/tắt cả vạch thụt lề mọi cấp (config/indent.lua) lẫn scope
require("config.toggle")("<leader>ug", "Indent guides", function() return vim.g.indent_guides end, function(on)
	vim.g.indent_guides = on
	require("config.indent").refresh()
	vim.g.miniindentscope_disable = not on
	if on then
		MiniIndentscope.draw()
	else
		MiniIndentscope.undraw()
	end
end)
