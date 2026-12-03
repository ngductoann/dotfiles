-- Harpoon 2: đánh dấu vài file hay dùng của project rồi nhảy thẳng tới theo số. Keymap như LazyVim (extras harpoon2).
--   <leader>H      thêm file hiện tại vào danh sách
--   <leader>h      quick menu (sửa danh sách như buffer: đổi thứ tự / xoá dòng, lưu khi đóng)
--   <leader>1..3   nhảy tới file thứ 1..3 (ít phím để popup mini.clue của <leader> gọn)
-- Danh sách lưu theo cwd (stdpath("data")/harpoon.json).
-- Lazy: nạp + setup ở lần bấm phím đầu tiên.
local util = require("config.util")

local harpoon = require("config.lazy").add({
	"https://github.com/nvim-lua/plenary.nvim",
	{ src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },
}, {
	config = function()
		local h = require("harpoon")
		h:setup({ settings = { save_on_toggle = true } })
		return h
	end,
})

local map = vim.keymap.set
map("n", "<leader>H", function() harpoon():list():add() end, { desc = "Harpoon File" })
map("n", "<leader>h", function()
	local h = harpoon()
	-- Rộng gần hết cửa sổ hiện tại (tính lúc mở, không phải lúc setup)
	h.ui:toggle_quick_menu(h:list(), {
		border = util.BORDER,
		ui_max_width = vim.api.nvim_win_get_width(0) - 4,
		ui_width_ratio = 1,
		title = " Harpoon ",
	})
end, { desc = "Harpoon Quick Menu" })
for i = 1, 3 do
	map("n", "<leader>" .. i, function() harpoon():list():select(i) end, { desc = "Harpoon to File " .. i })
end
