-- mini.nvim: một repo nhiều module. Ở đây: tải + các module chỉ cần setup().
-- Module có cấu hình riêng nằm ở plugins/mini-<tên>.lua (nạp sau file này, xem init.lua). Màu: lua/theme/groups/plugins.lua.
vim.pack.add({
	"https://github.com/nvim-mini/mini.nvim",
})

local lazy = require("config.lazy")
lazy.on_event({ "InsertEnter", "CmdlineEnter" }, function() require("mini.pairs").setup() end) -- chỉ map ở insert / cmdline
-- sa / sd / sr. Setup quét toàn bộ keymap cho mỗi phím nó tạo (~3 ms) => để sau lần vẽ màn hình đầu
lazy.later(function() require("mini.surround").setup() end)
require("mini.bufremove").setup()
require("mini.comment").setup() -- gc / gcc
require("mini.extra").setup()

require("config.toggle")(
	"<leader>up",
	"Auto pairs",
	function() return not vim.g.minipairs_disable end,
	function(on) vim.g.minipairs_disable = not on end
)
