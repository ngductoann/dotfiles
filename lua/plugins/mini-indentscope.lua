-- Indent guide duy nhất: scope hiện tại (kèm textobject ii/ai, motion [i ]i). Không có guide tĩnh.
local indent_exclude_ft = {
	"help",
	"mason",
	"ministarter",
	"minipick",
	"nvim-pack",
	"oil",
	"qf",
	"checkhealth",
	"bigfile",
}

require("mini.indentscope").setup({
	symbol = "╎",
	-- Không animation: scope hiện ngay, không vẽ lại nhiều lần khi di chuyển
	draw = { delay = 50, animation = require("mini.indentscope").gen_animation.none() },
	options = { try_as_border = true },
})
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_indentscope", { clear = true }),
	pattern = indent_exclude_ft,
	callback = function(ev) vim.b[ev.buf].miniindentscope_disable = true end,
})
