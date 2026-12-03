local map = vim.keymap.set

-- Thông báo góc trên phải; vim.notify đi qua mini.notify. Không hiện tiến trình LSP (spam khi server load):
-- server đang bận hiện ở statusline, message Info của server chỉ vào lịch sử (config/lsp.lua)
require("mini.notify").setup({
	lsp_progress = { enable = false },
	window = { config = { border = "single" } },
})
vim.notify = MiniNotify.make_notify()
map("n", "<leader>n", MiniNotify.show_history, { desc = "Notification history" })
